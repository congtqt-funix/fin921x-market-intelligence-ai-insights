-- 06_optimization_case_study.sql
-- Tối ưu hóa hiệu năng truy vấn đối chiếu đa bảng bằng B-Tree Index

-- 1. TRƯỚC KHI ĐÁNH INDEX
-- Đảm bảo bật Seq Scan mặc định và xóa Index cũ (nếu có) để quan sát kế hoạch Seq Scan ban đầu
SET enable_seqscan = ON;
DROP INDEX IF EXISTS idx_users_city;
DROP INDEX IF EXISTS idx_reviews_pain_point;

EXPLAIN ANALYZE
SELECT 
    u.user_id,
    u.full_name,
    u.city,
    r.review_text,
    r.severity_score,
    r.app_version
FROM users u
JOIN ai_review_insights r ON u.user_id = r.user_id
WHERE u.city = 'TP. Hồ Chí Minh' 
  AND r.pain_point_category = 'Lỗi giao dịch & Hệ thống';

-- 2. TẠO CHỈ MỤC B-TREE TẬP TRUNG
CREATE INDEX IF NOT EXISTS idx_users_city ON users(city);
CREATE INDEX IF NOT EXISTS idx_reviews_pain_point ON ai_review_insights(pain_point_category);

-- Trên tập dữ liệu mẫu quy mô nhỏ (1,000 - 2,000 dòng), tắt Seq Scan để kiểm chứng trực quan kế hoạch Bitmap Index Scan / Index Scan
SET enable_seqscan = OFF;

-- 3. SAU KHI ĐÁNH INDEX
-- Chiến lược thực thi: Chuyển sang Bitmap Index Scan / Index Scan trên chỉ mục
EXPLAIN ANALYZE
SELECT 
    u.user_id,
    u.full_name,
    u.city,
    r.review_text,
    r.severity_score,
    r.app_version
FROM users u
JOIN ai_review_insights r ON u.user_id = r.user_id
WHERE u.city = 'TP. Hồ Chí Minh' 
  AND r.pain_point_category = 'Lỗi giao dịch & Hệ thống';

SET enable_seqscan = ON;
