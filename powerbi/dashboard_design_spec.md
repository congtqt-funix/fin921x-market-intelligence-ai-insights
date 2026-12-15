# ĐẶC TẢ THIẾT KẾ POWER BI DASHBOARD: MARKET INTELLIGENCE & AI INSIGHTS

Dành cho Giám đốc Sản phẩm (CPO) và Giám đốc Marketing (CMO) ứng dụng Fintech.

---

## TRANG 1: MARKET & VOICE OF CUSTOMER (VoC) LANDSCAPE
* **Mục tiêu**: Bức tranh toàn cảnh tiếng nói khách hàng trên các kênh (Store, Hotline, Mạng xã hội).
* **Hàng KPI Cards**:
  - `[Total Feedback]`: Tổng số lượng phản hồi.
  - `[Avg Star Rating]`: Điểm số đánh giá sao trung bình (Target: > 4.2).
  - `[Negative Sentiment Rate %]`: Tỷ lệ cảm xúc tiêu cực.
  - `[Positive Sentiment Rate %]`: Tỷ lệ cảm xúc tích cực.
* **Biểu đồ Cột ngang**: Top Pain-points do GenAI trích xuất (`pain_point_category` vs `Count of review_id`).
* **Biểu đồ Đường (Trend Line)**: Xu hướng điểm sao trung bình qua từng tháng và phiên bản app (`review_month`, `app_version`).
* **Donut Chart**: Cơ cấu phản hồi theo kênh thu thập (`channel`: Google Play, App Store, Hotline, Social).
* **Slicers**: Phiên bản App (`app_version`), Thành phố (`city`), Độ tuổi (`age_group`).

---

## TRANG 2: AI INSIGHTS VS TRANSACTION IMPACT (ĐỐI CHIẾU THỰC TẾ)
* **Mục tiêu**: Kết nối dữ liệu định tính của AI với dữ liệu định lượng về dòng tiền và Churn.
* **Hàng KPI Cards**:
  - `[Total Affected Transaction Volume]`: Tổng giá trị giao dịch của nhóm khách hàng phản ánh.
  - `[Blended Failure Rate %]`: Tỷ lệ lỗi giao dịch của nhóm phàn nàn.
  - `[Affected User Churn Rate %]`: Tỷ lệ khách hàng rời bỏ app sau khi gặp sự cố.
* **Biểu đồ Cột đôi (Clustered Column Chart)**: 
  - Trục X: `pain_point_category`
  - Cột 1: `[group_churn_rate_pct]` (Tỷ lệ Churn %)
  - Cột 2: `[tx_failure_rate_pct]` (Tỷ lệ giao dịch lỗi %)
  *(Quan sát: Nhóm 'Lỗi giao dịch & Hệ thống' có tỷ lệ lỗi và Churn cao vọt).*
* **Bảng Ma trận Đối chiếu (Matrix Table)**:
  - Rows: `pain_point_category`, `feature_impacted`
  - Values: `total_impacted_users`, `group_churn_rate_pct`, `total_transaction_volume`, `avg_severity_score`.

---

## TRANG 3: STRATEGIC OPPORTUNITIES & PRODUCT RECOMMENDATIONS
* **Mục tiêu**: Tìm khoảng trống thị trường (Unmet Needs) và cảnh báo khách hàng VIP có nguy cơ mất.
* **Hàng KPI Cards**:
  - `[High Value at Risk Volume]`: Tổng dòng tiền của nhóm khách VIP đang bức xúc cần cứu gấp.
  - `[Unmet Needs User Count]`: Số lượng khách hàng đang khao khát tính năng mới chưa có trên app.
* **Biểu đồ Phân tán (Scatter Chart) - Ma trận Cơ hội Chiến lược**:
  - Trục X: `total_spend` (Quy mô chi tiêu của người dùng)
  - Trục Y: `negative_complaint_count` (Số lần phản ánh tiêu cực)
  - Legend: `strategic_segment` (Tô màu: Đỏ = High-Value at Risk, Xanh lá = High-Value Loyals, Tím = Unmet Need Seekers).
* **Bảng Đề xuất Cải tiến Sản phẩm do AI sinh ra (Strategic Action Table)**:
  - Cột: `user_id`, `full_name`, `strategic_segment`, `latest_ai_recommendation`, `income_tier`.
