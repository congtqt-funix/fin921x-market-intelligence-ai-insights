-- 04_cross_analysis_queries.sql
-- Bộ truy vấn SQL nâng cao đối chiếu giữa AI Insights và Dữ liệu Giao dịch thực tế

-- ==============================================================================
-- TRUY VẤN 1: ĐỐI CHIẾU PAIN-POINT VỚI TỶ LỆ CHURN & TỔNG DÒNG TIỀN BỊ ẢNH HƯỞNG
-- Đo lường nhóm phản ánh nào có tỷ lệ rời bỏ app cao nhất và thiệt hại dòng tiền
-- ==============================================================================
WITH pain_point_summary AS (
    SELECT
        r.pain_point_category,
        COUNT(DISTINCT r.user_id) AS total_users_complaining,
        COUNT(DISTINCT CASE WHEN u.churn_status = 'Yes' THEN u.user_id END) AS churned_users_count,
        ROUND(
            100.0 * COUNT(DISTINCT CASE WHEN u.churn_status = 'Yes' THEN u.user_id END) / 
            NULLIF(COUNT(DISTINCT r.user_id), 0), 2
        ) AS churn_rate_pct,
        ROUND(AVG(r.severity_score), 2) AS avg_severity
    FROM ai_review_insights r
    JOIN users u ON r.user_id = u.user_id
    GROUP BY r.pain_point_category
),
distinct_category_users AS (
    SELECT DISTINCT pain_point_category, user_id
    FROM ai_review_insights
)
SELECT
    p.pain_point_category,
    p.total_users_complaining,
    p.churned_users_count,
    p.churn_rate_pct,
    p.avg_severity,
    ROUND(
        100.0 * SUM(CASE WHEN t.status = 'Failed' THEN 1 ELSE 0 END) / 
        NULLIF(COUNT(t.tx_id), 0), 2
    ) AS user_group_tx_failed_pct,
    ROUND(SUM(t.amount)::NUMERIC, 2) AS total_affected_volume
FROM pain_point_summary p
LEFT JOIN distinct_category_users cu ON p.pain_point_category = cu.pain_point_category
LEFT JOIN transactions t ON cu.user_id = t.user_id
GROUP BY p.pain_point_category, p.total_users_complaining, p.churned_users_count, p.churn_rate_pct, p.avg_severity
ORDER BY p.churn_rate_pct DESC;


-- ==============================================================================
-- TRUY VẤN 2: PHÂN TÍCH XU HƯỚNG SỰ HÀI LÒNG THEO PHIÊN BẢN APP (APP VERSION DRIFT)
-- Dùng Window Function LAG để đo mức độ tăng/giảm rating trung bình qua các bản cập nhật
-- ==============================================================================
WITH version_metrics AS (
    SELECT
        app_version,
        COUNT(*) AS total_reviews,
        ROUND(AVG(rating), 2) AS avg_rating,
        ROUND(100.0 * SUM(CASE WHEN sentiment = 'Negative' THEN 1 ELSE 0 END) / COUNT(*), 2) AS negative_pct
    FROM ai_review_insights
    GROUP BY app_version
)
SELECT
    app_version,
    total_reviews,
    avg_rating,
    LAG(avg_rating) OVER (ORDER BY app_version) AS prev_version_rating,
    ROUND(avg_rating - LAG(avg_rating) OVER (ORDER BY app_version), 2) AS rating_change,
    negative_pct,
    ROUND(
        AVG(avg_rating) OVER (
            ORDER BY app_version
            ROWS BETWEEN 1 PRECEDING AND CURRENT ROW
        ), 2
    ) AS rolling_2version_avg_rating
FROM version_metrics
ORDER BY app_version;


-- ==============================================================================
-- TRUY VẤN 3: PHÂN KHÚC KHÁCH HÀNG CHIẾN LƯỢC (CUSTOMER SEGMENTATION BẰNG NTILE)
-- Chia 5 nhóm chi tiêu (NTILE) kết hợp mức độ phàn nàn AI để tìm nhóm "High-Value at Risk"
-- ==============================================================================
WITH user_tx AS (
    SELECT
        user_id,
        SUM(amount) AS total_spending,
        COUNT(tx_id) AS tx_count
    FROM transactions
    GROUP BY user_id
),
user_rev AS (
    SELECT
        user_id,
        COUNT(review_id) AS complaints_count,
        MAX(pain_point_category) AS primary_pain_point
    FROM ai_review_insights
    WHERE sentiment = 'Negative'
    GROUP BY user_id
),
user_aggregates AS (
    SELECT
        u.user_id,
        u.income_tier,
        u.churn_status,
        COALESCE(ut.total_spending, 0) AS total_spending,
        COALESCE(ut.tx_count, 0) AS tx_count,
        COALESCE(ur.complaints_count, 0) AS complaints_count,
        COALESCE(ur.primary_pain_point, 'Không có khiếu nại') AS primary_pain_point
    FROM users u
    LEFT JOIN user_tx ut ON u.user_id = ut.user_id
    LEFT JOIN user_rev ur ON u.user_id = ur.user_id
)
SELECT
    user_id,
    income_tier,
    churn_status,
    total_spending,
    tx_count,
    complaints_count,
    primary_pain_point,
    NTILE(5) OVER (ORDER BY total_spending DESC) AS spending_quintile,
    CASE
        WHEN NTILE(5) OVER (ORDER BY total_spending DESC) <= 2 AND complaints_count > 0 THEN 'High-Value at Risk'
        WHEN NTILE(5) OVER (ORDER BY total_spending DESC) <= 2 AND complaints_count = 0 THEN 'High-Value Loyals'
        WHEN NTILE(5) OVER (ORDER BY total_spending DESC) >= 4 AND complaints_count > 0 THEN 'Frustrated Low-Tier'
        ELSE 'Core Regulars'
    END AS strategic_segment
FROM user_aggregates
ORDER BY spending_quintile, complaints_count DESC;
