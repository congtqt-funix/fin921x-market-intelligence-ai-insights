-- 01_create_staging.sql
-- Tạo Database và các bảng Staging (100% cột kiểu TEXT) để nạp an toàn dữ liệu thô

CREATE DATABASE market_intelligence;
-- Kết nối vào database: \c market_intelligence

DROP TABLE IF EXISTS staging_reviews;
DROP TABLE IF EXISTS staging_users;
DROP TABLE IF EXISTS staging_transactions;

-- 1. Staging Reviews đã qua AI Enrichment
CREATE TABLE staging_reviews (
    review_id TEXT,
    user_id TEXT,
    review_text TEXT,
    rating TEXT,
    review_date TEXT,
    app_version TEXT,
    channel TEXT,
    sentiment TEXT,
    pain_point_category TEXT,
    severity_score TEXT,
    feature_impacted TEXT,
    strategic_recommendation TEXT
);

-- 2. Staging Users
CREATE TABLE staging_users (
    user_id TEXT,
    full_name TEXT,
    age_group TEXT,
    gender TEXT,
    city TEXT,
    income_tier TEXT,
    signup_date TEXT,
    churn_status TEXT
);

-- 3. Staging Transactions
CREATE TABLE staging_transactions (
    tx_id TEXT,
    user_id TEXT,
    tx_date TEXT,
    service_type TEXT,
    amount TEXT,
    fee TEXT,
    status TEXT
);

-- Các lệnh \copy nạp dữ liệu (học viên thay đổi đường dẫn tới thư mục data trên máy của mình):
-- \copy staging_reviews FROM 'duong_dan/ai_enriched_reviews.csv' WITH (FORMAT csv, HEADER true);
-- \copy staging_users FROM 'duong_dan/users.csv' WITH (FORMAT csv, HEADER true);
-- \copy staging_transactions FROM 'duong_dan/transactions.csv' WITH (FORMAT csv, HEADER true);
