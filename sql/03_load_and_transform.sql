-- 03_load_and_transform.sql
-- Ép kiểu dữ liệu và chuyển đổi từ bảng Staging sang các bảng quan hệ chính
-- Thứ tự: nạp users trước, sau đó nạp transactions và ai_review_insights

DELETE FROM ai_review_insights;
DELETE FROM transactions;
DELETE FROM users;

-- 1. Nạp bảng USERS
INSERT INTO users (
    user_id, full_name, age_group, gender, city, income_tier, signup_date, churn_status
)
SELECT
    user_id::INT,
    full_name,
    age_group,
    gender,
    city,
    income_tier,
    signup_date::DATE,
    churn_status
FROM staging_users;

-- 2. Nạp bảng TRANSACTIONS
INSERT INTO transactions (
    tx_id, user_id, tx_date, service_type, amount, fee, status
)
SELECT
    tx_id::INT,
    user_id::INT,
    tx_date::DATE,
    service_type,
    amount::NUMERIC,
    fee::NUMERIC,
    status
FROM staging_transactions;

-- 3. Nạp bảng AI_REVIEW_INSIGHTS
INSERT INTO ai_review_insights (
    review_id, user_id, review_text, rating, review_date, app_version,
    channel, sentiment, pain_point_category, severity_score, feature_impacted, strategic_recommendation
)
SELECT
    review_id::INT,
    user_id::INT,
    review_text,
    rating::SMALLINT,
    review_date::DATE,
    app_version,
    channel,
    sentiment,
    pain_point_category,
    severity_score::SMALLINT,
    feature_impacted,
    strategic_recommendation
FROM staging_reviews;
