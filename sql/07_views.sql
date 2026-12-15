-- 07_views.sql
-- 3 SQL Views làm tầng dữ liệu báo cáo (Data Mart) cấp nguồn trực tiếp cho Power BI / Looker Studio Dashboard

-- ==============================================================================
-- VIEW 1: TOÀN CẢNH VOICE OF CUSTOMER & THỊ TRƯỜNG (Cấp cho Trang 1 Dashboard)
-- ==============================================================================
CREATE OR REPLACE VIEW vw_market_voc_overview AS
SELECT
    r.review_id,
    r.user_id,
    r.review_date,
    DATE_TRUNC('month', r.review_date)::DATE AS review_month,
    r.app_version,
    r.channel,
    r.rating,
    r.sentiment,
    r.pain_point_category,
    r.severity_score,
    r.feature_impacted,
    u.city,
    u.age_group,
    u.income_tier,
    u.churn_status
FROM ai_review_insights r
JOIN users u ON r.user_id = u.user_id;


-- ==============================================================================
-- VIEW 2: ĐỐI CHIẾU AI INSIGHTS VỚI GIAO DỊCH THỰC TẾ (Cấp cho Trang 2 Dashboard)
-- ==============================================================================
CREATE OR REPLACE VIEW vw_ai_transaction_matrix AS
WITH user_tx_summary AS (
    SELECT
        user_id,
        COUNT(tx_id) AS tx_count,
        SUM(CASE WHEN status = 'Failed' THEN 1 ELSE 0 END) AS failed_tx_count,
        SUM(amount) AS tx_volume,
        SUM(fee) AS fee_volume
    FROM transactions
    GROUP BY user_id
),
category_review_metrics AS (
    SELECT
        pain_point_category,
        feature_impacted,
        COUNT(DISTINCT review_id) AS total_feedback_count,
        ROUND(AVG(severity_score), 2) AS avg_severity_score,
        ROUND(AVG(rating), 2) AS avg_satisfaction_rating
    FROM ai_review_insights
    GROUP BY pain_point_category, feature_impacted
),
distinct_cat_users AS (
    SELECT DISTINCT pain_point_category, feature_impacted, user_id
    FROM ai_review_insights
)
SELECT
    m.pain_point_category,
    m.feature_impacted,
    m.total_feedback_count,
    m.avg_severity_score,
    m.avg_satisfaction_rating,
    COUNT(DISTINCT u.user_id) AS total_impacted_users,
    COUNT(DISTINCT CASE WHEN u.churn_status = 'Yes' THEN u.user_id END) AS churned_users_count,
    ROUND(
        100.0 * COUNT(DISTINCT CASE WHEN u.churn_status = 'Yes' THEN u.user_id END) /
        NULLIF(COUNT(DISTINCT u.user_id), 0), 2
    ) AS group_churn_rate_pct,
    COALESCE(SUM(ut.tx_count), 0) AS total_transactions_run,
    COALESCE(SUM(ut.failed_tx_count), 0) AS failed_tx_count,
    ROUND(
        100.0 * COALESCE(SUM(ut.failed_tx_count), 0) /
        NULLIF(COALESCE(SUM(ut.tx_count), 0), 0), 2
    ) AS tx_failure_rate_pct,
    COALESCE(SUM(ut.tx_volume), 0) AS total_transaction_volume,
    COALESCE(SUM(ut.fee_volume), 0) AS total_fee_revenue
FROM category_review_metrics m
JOIN distinct_cat_users dcu
  ON m.pain_point_category = dcu.pain_point_category
 AND m.feature_impacted = dcu.feature_impacted
JOIN users u ON dcu.user_id = u.user_id
LEFT JOIN user_tx_summary ut ON u.user_id = ut.user_id
GROUP BY
    m.pain_point_category,
    m.feature_impacted,
    m.total_feedback_count,
    m.avg_severity_score,
    m.avg_satisfaction_rating;


-- ==============================================================================
-- VIEW 3: PHÂN KHÚC KHÁCH HÀNG & KHOẢNG TRỐNG THỊ TRƯỜNG (Cấp cho Trang 3 Dashboard)
-- ==============================================================================
CREATE OR REPLACE VIEW vw_strategic_segments AS
WITH user_tx_agg AS (
    SELECT
        user_id,
        COALESCE(SUM(amount), 0) AS total_spend,
        COALESCE(COUNT(tx_id), 0) AS tx_count,
        COALESCE(SUM(fee), 0) AS fee_paid
    FROM transactions
    GROUP BY user_id
),
user_rev_agg AS (
    SELECT
        user_id,
        COUNT(review_id) AS review_count,
        SUM(CASE WHEN sentiment = 'Negative' THEN 1 ELSE 0 END) AS negative_complaint_count,
        MAX(CASE WHEN pain_point_category = 'Nhu cầu tính năng mới (Unmet Needs)' THEN 1 ELSE 0 END) AS has_unmet_needs,
        MAX(strategic_recommendation) AS latest_ai_recommendation
    FROM ai_review_insights
    GROUP BY user_id
),
user_metric_base AS (
    SELECT
        u.user_id,
        u.full_name,
        u.city,
        u.age_group,
        u.income_tier,
        u.churn_status,
        COALESCE(ut.total_spend, 0) AS total_spend,
        COALESCE(ut.tx_count, 0) AS tx_count,
        COALESCE(ut.fee_paid, 0) AS fee_paid,
        COALESCE(ur.review_count, 0) AS review_count,
        COALESCE(ur.negative_complaint_count, 0) AS negative_complaint_count,
        COALESCE(ur.has_unmet_needs, 0) AS has_unmet_needs,
        COALESCE(ur.latest_ai_recommendation, 'Duy trì chăm sóc định kỳ') AS latest_ai_recommendation
    FROM users u
    LEFT JOIN user_tx_agg ut ON u.user_id = ut.user_id
    LEFT JOIN user_rev_agg ur ON u.user_id = ur.user_id
)
SELECT
    user_id,
    full_name,
    city,
    age_group,
    income_tier,
    churn_status,
    total_spend,
    tx_count,
    fee_paid,
    negative_complaint_count,
    has_unmet_needs,
    latest_ai_recommendation,
    NTILE(5) OVER (ORDER BY total_spend DESC) AS spending_tier_quintile,
    CASE
        WHEN total_spend >= 10000000 AND negative_complaint_count > 0 THEN 'High-Value at Risk'
        WHEN total_spend >= 10000000 AND negative_complaint_count = 0 THEN 'High-Value Loyals'
        WHEN has_unmet_needs = 1 THEN 'Unmet Need Seekers'
        WHEN churn_status = 'Yes' THEN 'Lost / Churned Users'
        ELSE 'Core Regulars'
    END AS strategic_segment
FROM user_metric_base;
