-- ============================================================================
-- FILE HỖ TRỢ QUAY VIDEO TUẦN 3 (COPY-PASTE TỪNG BƯỚC VÀO SQLITEONLINE POSTGRESQL)
-- Thứ tự: Bấm PostgreSQL -> Click to connect -> Import 3 file CSV (Column name: First line)
-- ============================================================================

-- [BƯỚC 1] TẠO 3 BẢNG QUAN HỆ 3NF
DROP VIEW IF EXISTS vw_strategic_segments;
DROP VIEW IF EXISTS vw_ai_transaction_matrix;
DROP VIEW IF EXISTS vw_market_voc_overview;
DROP TABLE IF EXISTS ai_review_insights;
DROP TABLE IF EXISTS transactions;
DROP TABLE IF EXISTS users;

CREATE TABLE users (
    user_id INT PRIMARY KEY, full_name VARCHAR(100), age_group VARCHAR(20),
    gender VARCHAR(10), city VARCHAR(50), income_tier VARCHAR(30),
    signup_date DATE, churn_status VARCHAR(5)
);
CREATE TABLE transactions (
    tx_id INT PRIMARY KEY, user_id INT REFERENCES users(user_id), tx_date DATE,
    service_type VARCHAR(50), amount NUMERIC(14,2), fee NUMERIC(10,2), status VARCHAR(20)
);
CREATE TABLE ai_review_insights (
    review_id INT PRIMARY KEY, user_id INT REFERENCES users(user_id), review_text TEXT,
    rating SMALLINT, review_date DATE, app_version VARCHAR(20), channel VARCHAR(50),
    sentiment VARCHAR(20), pain_point_category VARCHAR(100), severity_score SMALLINT,
    feature_impacted VARCHAR(100), strategic_recommendation TEXT
);

-- [BƯỚC 2] NẠP DỮ LIỆU TỪ STAGING SANG 3NF (CHA TRƯỚC - CON SAU)
DELETE FROM ai_review_insights;
DELETE FROM transactions;
DELETE FROM users;

INSERT INTO users (user_id, full_name, age_group, gender, city, income_tier, signup_date, churn_status)
SELECT user_id::INT, full_name, age_group, gender, city, income_tier, signup_date::DATE, churn_status FROM staging_users;

INSERT INTO transactions (tx_id, user_id, tx_date, service_type, amount, fee, status)
SELECT tx_id::INT, user_id::INT, tx_date::DATE, service_type, amount::NUMERIC, fee::NUMERIC, status FROM staging_transactions;

INSERT INTO ai_review_insights (
    review_id, user_id, review_text, rating, review_date, app_version,
    channel, sentiment, pain_point_category, severity_score, feature_impacted, strategic_recommendation
)
SELECT
    review_id::INT, user_id::INT, review_text, rating::SMALLINT, review_date::DATE, app_version,
    channel, sentiment, pain_point_category, severity_score::SMALLINT, feature_impacted, strategic_recommendation
FROM staging_reviews;

-- [BƯỚC 3.1] TRUY VẤN 1: PAIN-POINT GÂY CHURN & THIỆT HẠI DÒNG TIỀN CAO NHẤT
WITH pain_point_summary AS (
    SELECT
        r.pain_point_category,
        COUNT(DISTINCT r.user_id) AS total_users_complaining,
        COUNT(DISTINCT CASE WHEN u.churn_status = 'Yes' THEN u.user_id END) AS churned_users_count,
        ROUND(100.0 * COUNT(DISTINCT CASE WHEN u.churn_status = 'Yes' THEN u.user_id END) / NULLIF(COUNT(DISTINCT r.user_id), 0), 2) AS churn_rate_pct,
        ROUND(AVG(r.severity_score), 2) AS avg_severity
    FROM ai_review_insights r JOIN users u ON r.user_id = u.user_id GROUP BY r.pain_point_category
),
distinct_category_users AS (SELECT DISTINCT pain_point_category, user_id FROM ai_review_insights)
SELECT
    p.pain_point_category, p.total_users_complaining, p.churned_users_count, p.churn_rate_pct, p.avg_severity,
    ROUND(100.0 * SUM(CASE WHEN t.status = 'Failed' THEN 1 ELSE 0 END) / NULLIF(COUNT(t.tx_id), 0), 2) AS user_group_tx_failed_pct,
    ROUND(SUM(t.amount)::NUMERIC, 2) AS total_affected_volume
FROM pain_point_summary p
LEFT JOIN distinct_category_users cu ON p.pain_point_category = cu.pain_point_category
LEFT JOIN transactions t ON cu.user_id = t.user_id
GROUP BY p.pain_point_category, p.total_users_complaining, p.churned_users_count, p.churn_rate_pct, p.avg_severity
ORDER BY p.churn_rate_pct DESC;

-- [BƯỚC 3.2] TRUY VẤN 2: APP VERSION DRIFT BẰNG WINDOW FUNCTION LAG()
WITH version_metrics AS (
    SELECT app_version, COUNT(*) AS total_reviews, ROUND(AVG(rating), 2) AS avg_rating,
           ROUND(100.0 * SUM(CASE WHEN sentiment = 'Negative' THEN 1 ELSE 0 END) / COUNT(*), 2) AS negative_pct
    FROM ai_review_insights GROUP BY app_version
)
SELECT
    app_version, total_reviews, avg_rating,
    LAG(avg_rating) OVER (ORDER BY app_version) AS prev_version_rating,
    ROUND(avg_rating - LAG(avg_rating) OVER (ORDER BY app_version), 2) AS rating_change,
    negative_pct,
    ROUND(AVG(avg_rating) OVER (ORDER BY app_version ROWS BETWEEN 1 PRECEDING AND CURRENT ROW), 2) AS rolling_2version_avg_rating
FROM version_metrics ORDER BY app_version;

-- [BƯỚC 3.3] TRUY VẤN 3: PHÂN KHÚC KHÁCH HÀNG CHIẾN LƯỢC BẰNG NTILE(5)
WITH user_tx AS (SELECT user_id, SUM(amount) AS total_spending, COUNT(tx_id) AS tx_count FROM transactions GROUP BY user_id),
user_rev AS (SELECT user_id, COUNT(review_id) AS complaints_count, MAX(pain_point_category) AS primary_pain_point FROM ai_review_insights WHERE sentiment = 'Negative' GROUP BY user_id),
user_aggregates AS (
    SELECT u.user_id, u.income_tier, u.churn_status, COALESCE(ut.total_spending, 0) AS total_spending,
           COALESCE(ut.tx_count, 0) AS tx_count, COALESCE(ur.complaints_count, 0) AS complaints_count,
           COALESCE(ur.primary_pain_point, 'Không có khiếu nại') AS primary_pain_point
    FROM users u LEFT JOIN user_tx ut ON u.user_id = ut.user_id LEFT JOIN user_rev ur ON u.user_id = ur.user_id
)
SELECT
    user_id, income_tier, churn_status, total_spending, tx_count, complaints_count, primary_pain_point,
    NTILE(5) OVER (ORDER BY total_spending DESC) AS spending_quintile,
    CASE
        WHEN NTILE(5) OVER (ORDER BY total_spending DESC) <= 2 AND complaints_count > 0 THEN 'High-Value at Risk'
        WHEN NTILE(5) OVER (ORDER BY total_spending DESC) <= 2 AND complaints_count = 0 THEN 'High-Value Loyals'
        WHEN NTILE(5) OVER (ORDER BY total_spending DESC) >= 4 AND complaints_count > 0 THEN 'Frustrated Low-Tier'
        ELSE 'Core Regulars'
    END AS strategic_segment
FROM user_aggregates ORDER BY spending_quintile, complaints_count DESC LIMIT 30;


-- [BƯỚC 4] STORED FUNCTION TRA CỨU NHANH HỒ SƠ THỊ TRƯỜNG KHÁCH HÀNG
CREATE OR REPLACE FUNCTION get_customer_market_profile(p_user_id INT)
RETURNS TABLE (
    user_id INT, full_name VARCHAR(100), city VARCHAR(50), income_tier VARCHAR(30),
    total_spending NUMERIC, total_transactions BIGINT, total_complaints BIGINT,
    primary_pain_point VARCHAR(100), suggested_action TEXT
) AS $$
BEGIN
    RETURN QUERY
    WITH user_tx AS (
        SELECT t.user_id, COALESCE(SUM(t.amount), 0) AS spend, COUNT(t.tx_id) AS txs
        FROM transactions t WHERE t.user_id = p_user_id GROUP BY t.user_id
    ),
    user_reviews AS (
        SELECT r.user_id, COUNT(r.review_id) AS complaints, MAX(r.pain_point_category) AS pain_point
        FROM ai_review_insights r WHERE r.user_id = p_user_id AND r.sentiment = 'Negative' GROUP BY r.user_id
    )
    SELECT
        u.user_id, u.full_name, u.city, u.income_tier,
        COALESCE(ut.spend, 0)::NUMERIC, COALESCE(ut.txs, 0), COALESCE(ur.complaints, 0),
        COALESCE(ur.pain_point, 'Không có phản ánh tiêu cực')::VARCHAR(100),
        CASE
            WHEN COALESCE(ut.spend, 0) >= 10000000 AND COALESCE(ur.complaints, 0) > 0 THEN
                'Ưu tiên CSKH gọi điện chăm sóc 1-1 ngay, tặng voucher phí 100k để giữ chân khách VIP'
            WHEN COALESCE(ur.pain_point, '') LIKE '%eKYC%' THEN
                'Chuyển hồ sơ sang bộ phận kỹ thuật hỗ trợ định danh sinh trắc học trực tiếp'
            WHEN COALESCE(ur.pain_point, '') LIKE '%Phí%' THEN
                'Gợi ý nâng cấp gói thành viên miễn phí giao dịch trọn đời'
            ELSE 'Duy trì gửi thông báo khuyến mãi dịch vụ thường kỳ'
        END
    FROM users u LEFT JOIN user_tx ut ON u.user_id = ut.user_id LEFT JOIN user_reviews ur ON u.user_id = ur.user_id
    WHERE u.user_id = p_user_id;
END;
$$ LANGUAGE plpgsql;

SELECT * FROM get_customer_market_profile(1005);

-- [BƯỚC 5.1] ĐO EXPLAIN ANALYZE TRƯỚC KHI ĐÁNH INDEX (SEQ SCAN)
SET enable_seqscan = ON;
DROP INDEX IF EXISTS idx_users_city;
DROP INDEX IF EXISTS idx_reviews_pain_point;

EXPLAIN ANALYZE
SELECT u.user_id, u.full_name, u.city, r.review_text, r.severity_score, r.app_version
FROM users u JOIN ai_review_insights r ON u.user_id = r.user_id
WHERE u.city = 'TP. Hồ Chí Minh' AND r.pain_point_category = 'Lỗi giao dịch & Hệ thống';

-- [BƯỚC 5.2] TẠO B-TREE INDEX & ĐO LẠI EXPLAIN ANALYZE (BITMAP INDEX SCAN)
CREATE INDEX IF NOT EXISTS idx_users_city ON users(city);
CREATE INDEX IF NOT EXISTS idx_reviews_pain_point ON ai_review_insights(pain_point_category);
SET enable_seqscan = OFF;

EXPLAIN ANALYZE
SELECT u.user_id, u.full_name, u.city, r.review_text, r.severity_score, r.app_version
FROM users u JOIN ai_review_insights r ON u.user_id = r.user_id
WHERE u.city = 'TP. Hồ Chí Minh' AND r.pain_point_category = 'Lỗi giao dịch & Hệ thống';

SET enable_seqscan = ON;

-- [BƯỚC 6] ĐÓNG GÓI 3 REPORTING VIEWS LÀM TẦNG DATA MART CHO BI DASHBOARD
CREATE OR REPLACE VIEW vw_market_voc_overview AS
SELECT
    r.review_id, r.user_id, r.review_date, DATE_TRUNC('month', r.review_date)::DATE AS review_month,
    r.app_version, r.channel, r.rating, r.sentiment, r.pain_point_category,
    r.severity_score, r.feature_impacted, u.city, u.age_group, u.income_tier, u.churn_status
FROM ai_review_insights r JOIN users u ON r.user_id = u.user_id;

CREATE OR REPLACE VIEW vw_ai_transaction_matrix AS
WITH user_tx_summary AS (
    SELECT user_id, COUNT(tx_id) AS tx_count, SUM(CASE WHEN status = 'Failed' THEN 1 ELSE 0 END) AS failed_tx_count,
           SUM(amount) AS tx_volume, SUM(fee) AS fee_volume
    FROM transactions GROUP BY user_id
),
category_review_metrics AS (
    SELECT pain_point_category, feature_impacted, COUNT(DISTINCT review_id) AS total_feedback_count,
           ROUND(AVG(severity_score), 2) AS avg_severity_score, ROUND(AVG(rating), 2) AS avg_satisfaction_rating
    FROM ai_review_insights GROUP BY pain_point_category, feature_impacted
),
distinct_cat_users AS (SELECT DISTINCT pain_point_category, feature_impacted, user_id FROM ai_review_insights)
SELECT
    m.pain_point_category, m.feature_impacted, m.total_feedback_count, m.avg_severity_score, m.avg_satisfaction_rating,
    COUNT(DISTINCT u.user_id) AS total_impacted_users,
    COUNT(DISTINCT CASE WHEN u.churn_status = 'Yes' THEN u.user_id END) AS churned_users_count,
    ROUND(100.0 * COUNT(DISTINCT CASE WHEN u.churn_status = 'Yes' THEN u.user_id END) / NULLIF(COUNT(DISTINCT u.user_id), 0), 2) AS group_churn_rate_pct,
    COALESCE(SUM(ut.tx_count), 0) AS total_transactions_run,
    COALESCE(SUM(ut.failed_tx_count), 0) AS failed_tx_count,
    ROUND(100.0 * COALESCE(SUM(ut.failed_tx_count), 0) / NULLIF(COALESCE(SUM(ut.tx_count), 0), 0), 2) AS tx_failure_rate_pct,
    COALESCE(SUM(ut.tx_volume), 0) AS total_transaction_volume,
    COALESCE(SUM(ut.fee_volume), 0) AS total_fee_revenue
FROM category_review_metrics m
JOIN distinct_cat_users dcu ON m.pain_point_category = dcu.pain_point_category AND m.feature_impacted = dcu.feature_impacted
JOIN users u ON dcu.user_id = u.user_id LEFT JOIN user_tx_summary ut ON u.user_id = ut.user_id
GROUP BY m.pain_point_category, m.feature_impacted, m.total_feedback_count, m.avg_severity_score, m.avg_satisfaction_rating;

CREATE OR REPLACE VIEW vw_strategic_segments AS
WITH user_tx_agg AS (
    SELECT user_id, COALESCE(SUM(amount), 0) AS total_spend, COALESCE(COUNT(tx_id), 0) AS tx_count, COALESCE(SUM(fee), 0) AS fee_paid
    FROM transactions GROUP BY user_id
),
user_rev_agg AS (
    SELECT user_id, COUNT(review_id) AS review_count,
           SUM(CASE WHEN sentiment = 'Negative' THEN 1 ELSE 0 END) AS negative_complaint_count,
           MAX(CASE WHEN pain_point_category = 'Nhu cầu tính năng mới (Unmet Needs)' THEN 1 ELSE 0 END) AS has_unmet_needs,
           MAX(strategic_recommendation) AS latest_ai_recommendation
    FROM ai_review_insights GROUP BY user_id
),
user_metric_base AS (
    SELECT u.user_id, u.full_name, u.city, u.age_group, u.income_tier, u.churn_status,
           COALESCE(ut.total_spend, 0) AS total_spend, COALESCE(ut.tx_count, 0) AS tx_count, COALESCE(ut.fee_paid, 0) AS fee_paid,
           COALESCE(ur.review_count, 0) AS review_count, COALESCE(ur.negative_complaint_count, 0) AS negative_complaint_count,
           COALESCE(ur.has_unmet_needs, 0) AS has_unmet_needs,
           COALESCE(ur.latest_ai_recommendation, 'Duy trì chăm sóc định kỳ') AS latest_ai_recommendation
    FROM users u LEFT JOIN user_tx_agg ut ON u.user_id = ut.user_id LEFT JOIN user_rev_agg ur ON u.user_id = ur.user_id
)
SELECT
    user_id, full_name, city, age_group, income_tier, churn_status, total_spend, tx_count, fee_paid,
    negative_complaint_count, has_unmet_needs, latest_ai_recommendation,
    NTILE(5) OVER (ORDER BY total_spend DESC) AS spending_tier_quintile,
    CASE
        WHEN total_spend >= 10000000 AND negative_complaint_count > 0 THEN 'High-Value at Risk'
        WHEN total_spend >= 10000000 AND negative_complaint_count = 0 THEN 'High-Value Loyals'
        WHEN has_unmet_needs = 1 THEN 'Unmet Need Seekers'
        WHEN churn_status = 'Yes' THEN 'Lost / Churned Users'
        ELSE 'Core Regulars'
    END AS strategic_segment
FROM user_metric_base;

SELECT * FROM vw_ai_transaction_matrix ORDER BY group_churn_rate_pct DESC;
