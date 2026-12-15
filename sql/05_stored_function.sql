-- 05_stored_function.sql
-- Hàm tra cứu hồ sơ thị trường & mức độ rủi ro rời bỏ (Churn Risk) theo từng khách hàng

CREATE OR REPLACE FUNCTION get_customer_market_profile(p_user_id INT)
RETURNS TABLE (
    user_id INT,
    full_name VARCHAR(100),
    city VARCHAR(50),
    income_tier VARCHAR(30),
    total_spending NUMERIC,
    total_transactions BIGINT,
    total_complaints BIGINT,
    primary_pain_point VARCHAR(100),
    suggested_action TEXT
) AS $$
BEGIN
    RETURN QUERY
    WITH user_tx AS (
        SELECT 
            t.user_id,
            COALESCE(SUM(t.amount), 0) AS spend,
            COUNT(t.tx_id) AS txs
        FROM transactions t
        WHERE t.user_id = p_user_id
        GROUP BY t.user_id
    ),
    user_reviews AS (
        SELECT 
            r.user_id,
            COUNT(r.review_id) AS complaints,
            MAX(r.pain_point_category) AS pain_point
        FROM ai_review_insights r
        WHERE r.user_id = p_user_id AND r.sentiment = 'Negative'
        GROUP BY r.user_id
    )
    SELECT
        u.user_id,
        u.full_name,
        u.city,
        u.income_tier,
        COALESCE(ut.spend, 0)::NUMERIC AS total_spending,
        COALESCE(ut.txs, 0) AS total_transactions,
        COALESCE(ur.complaints, 0) AS total_complaints,
        COALESCE(ur.pain_point, 'Không có phản ánh tiêu cực')::VARCHAR(100) AS primary_pain_point,
        CASE
            WHEN COALESCE(ut.spend, 0) >= 10000000 AND COALESCE(ur.complaints, 0) > 0 THEN 
                'Ưu tiên CSKH gọi điện chăm sóc 1-1 ngay, tặng voucher phí 100k để giữ chân khách VIP'
            WHEN COALESCE(ur.pain_point, '') LIKE '%eKYC%' THEN 
                'Chuyển hồ sơ sang bộ phận kỹ thuật hỗ trợ định danh sinh trắc học trực tiếp'
            WHEN COALESCE(ur.pain_point, '') LIKE '%Phí%' THEN 
                'Gợi ý nâng cấp gói thành viên miễn phí giao dịch trọn đời'
            ELSE 
                'Duy trì gửi thông báo khuyến mãi dịch vụ thường kỳ'
        END AS suggested_action
    FROM users u
    LEFT JOIN user_tx ut ON u.user_id = ut.user_id
    LEFT JOIN user_reviews ur ON u.user_id = ur.user_id
    WHERE u.user_id = p_user_id;
END;
$$ LANGUAGE plpgsql;

-- Test hàm:
-- SELECT * FROM get_customer_market_profile(1005);
