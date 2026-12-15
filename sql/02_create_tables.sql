-- 02_create_tables.sql
-- Khởi tạo mô hình quan hệ 3 bảng chính có ràng buộc toàn vẹn khóa chính (PK) và khóa ngoại (FK)

DROP VIEW IF EXISTS vw_strategic_segments;
DROP VIEW IF EXISTS vw_ai_transaction_matrix;
DROP VIEW IF EXISTS vw_market_voc_overview;
DROP TABLE IF EXISTS ai_review_insights;
DROP TABLE IF EXISTS transactions;
DROP TABLE IF EXISTS users;

-- 1. Bảng người dùng (USERS - Parent Table)
CREATE TABLE users (
    user_id          INT PRIMARY KEY,
    full_name        VARCHAR(100),
    age_group        VARCHAR(20),
    gender           VARCHAR(10),
    city             VARCHAR(50),
    income_tier      VARCHAR(30),
    signup_date      DATE,
    churn_status     VARCHAR(5)
);

-- 2. Bảng giao dịch tài chính (TRANSACTIONS - Child Table liên kết users)
CREATE TABLE transactions (
    tx_id            INT PRIMARY KEY,
    user_id          INT REFERENCES users(user_id),
    tx_date          DATE,
    service_type     VARCHAR(50),
    amount           NUMERIC(14,2),
    fee              NUMERIC(10,2),
    status           VARCHAR(20)
);

-- 3. Bảng phân tích tiếng nói khách hàng do AI trích xuất (AI_REVIEW_INSIGHTS)
CREATE TABLE ai_review_insights (
    review_id                INT PRIMARY KEY,
    user_id                  INT REFERENCES users(user_id),
    review_text              TEXT,
    rating                   SMALLINT,
    review_date              DATE,
    app_version              VARCHAR(20),
    channel                  VARCHAR(50),
    sentiment                VARCHAR(20),
    pain_point_category      VARCHAR(100),
    severity_score           SMALLINT,
    feature_impacted         VARCHAR(100),
    strategic_recommendation TEXT
);
