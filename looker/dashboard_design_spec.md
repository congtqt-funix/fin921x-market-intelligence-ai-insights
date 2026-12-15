# ĐẶC TẢ THIẾT KẾ GOOGLE LOOKER STUDIO DASHBOARD: MARKET INTELLIGENCE & AI INSIGHTS

Tài liệu thiết kế Dashboard 3 trang trên **Google Looker Studio (`lookerstudio.google.com`)** dành cho Giám đốc Sản phẩm (CPO) và Giám đốc Marketing (CMO). *(Nếu triển khai trên Power BI Desktop, ánh xạ 1-1 từ các bảng `vw_*` sang Model và dùng bộ công thức trong `DAX_measures.txt`).*

> **🔗 Dashboard Mẫu Đã Dựng Thực Tế (Public View)**: [`https://lookerstudio.google.com/reporting/cbc5967a-9e87-4441-85a3-95290b930a04`](https://lookerstudio.google.com/reporting/cbc5967a-9e87-4441-85a3-95290b930a04) *(Trạng thái chia sẻ: `Không công khai` — Bất kỳ ai có đường liên kết đều xem được 3 trang tương tác).*

---

## KIẾN TRÚC NGUỒN DỮ LIỆU TRÊN LOOKER STUDIO (3 CSV — KHÔNG CẦN BLEND DATA)

Thay vì gộp chung 3 file vào 1 bảng phẳng (sẽ tái phạm bẫy **Fan-out Trap** làm nhân bản tiền giao dịch), báo cáo sử dụng **3 Nguồn dữ liệu độc lập** tải trực tiếp qua trình kết nối **`Tải tệp CSV lên`** (`Upload CSV files`), áp dụng nguyên tắc **"1 Trang = 1 View"**:

1. `vw_market_voc_overview.csv` (2.000 dòng chi tiết phản hồi) → dùng cho **Trang 1**.
2. `vw_ai_transaction_matrix.csv` (6 dòng tổng hợp tác động dòng tiền) → dùng cho **Trang 2**.
3. `vw_strategic_segments.csv` (1.000 dòng chân dung khách hàng) → dùng cho **Trang 3**.

### Quy trình Upload CSV lên Looker Studio:
1. Mở `lookerstudio.google.com` → bấm **`+ Tạo` → `Báo cáo` (Blank Report)**.
2. Tại cửa sổ **Thêm dữ liệu vào báo cáo**, chọn **`Tải tệp CSV lên`** → bấm **`+ Tạo tập dữ liệu`**, đặt tên nguồn → **`Tiếp tục`** → kéo/chọn `vw_market_voc_overview.csv` → đợi trạng thái chuyển xanh (`Đã tải lên`) → bấm **`Thêm`**.
3. Bấm **`+ Thêm dữ liệu` (`Add data`)** trên thanh công cụ → chọn **`Tải tệp CSV lên`** để nạp tiếp `vw_ai_transaction_matrix.csv` và làm tương tự cho `vw_strategic_segments.csv`.
4. Ở mỗi biểu đồ được kéo ra trên từng trang, chọn đúng **`Nguồn dữ liệu`** trong bảng Thuộc tính bên phải.

---

## TRANG 1: MARKET & VOICE OF CUSTOMER (VoC) LANDSCAPE *(What)*
* **Nguồn dữ liệu**: `vw_market_voc_overview.csv`
* **Bộ lọc tương tác (Drop-down lists)**: `app_version`, `city`, `channel`.
* **4 Scorecards (KPI Cards)**:
  - `Total Feedback` (`COUNT(review_id)`) — 2.000
  - `Avg Star Rating` (`AVG(rating)`) — 2,53
  - `Negative Sentiment Rate %` — 64,80%
  - `Positive Sentiment Rate %` — 14,50%
* **Biểu đồ thanh ngang (Bar Chart)**: Dimension `pain_point_category`, Metric `Record Count` (Sắp xếp giảm dần → `Lỗi giao dịch & Hệ thống`: 575).
* **Biểu đồ đường / Bảng xu hướng theo phiên bản**: Dimension `app_version` (hoặc `review_month` + Breakdown `app_version`), Metric `AVG(rating)` (Làm rõ cú tụt ở `v3.4.0` còn `2,09` sao và hồi phục `3,55` sao ở `v3.5.0`).
* **Donut Chart**: Dimension `channel`, Metric `Record Count`.

---

## TRANG 2: AI INSIGHTS VS TRANSACTION IMPACT *(So What)*
* **Nguồn dữ liệu**: `vw_ai_transaction_matrix.csv`
* **3 Scorecards (KPI Cards)**:
  - `Total Affected Transaction Volume`: `SUM(total_transaction_volume)` (~13,70 tỷ VNĐ)
  - `Blended Failure Rate %`: `SUM(failed_tx_count) / SUM(total_transactions_run)` (dạng Percent)
  - `Affected User Churn Rate %`: `SUM(churned_users_count) / SUM(total_impacted_users)` (dạng Percent)
* **Biểu đồ cột nhóm (Combo / Clustered Column Chart)**:
  - Dimension: `pain_point_category`
  - Metrics: `group_churn_rate_pct`, `tx_failure_rate_pct`
* **Bảng chi tiết (Table with heatmap)**:
  - Dimensions: `pain_point_category`, `feature_impacted`
  - Metrics: `total_impacted_users`, `group_churn_rate_pct`, `tx_failure_rate_pct`, `total_transaction_volume`, `avg_severity_score`.

---

## TRANG 3: STRATEGIC OPPORTUNITIES & PRODUCT RECOMMENDATIONS *(Now What)*
* **Nguồn dữ liệu**: `vw_strategic_segments.csv`
* **Bộ lọc tương tác (Drop-down / Filter control)**: `strategic_segment`, `income_tier`.
* **2 Scorecards (KPI Cards)**:
  - `High Value at Risk Volume`: `SUM(CASE WHEN strategic_segment = "High-Value at Risk" THEN total_spend ELSE 0 END)` (~4,98 tỷ VNĐ từ 154 VIP)
  - `Unmet Needs User Count`: `SUM(has_unmet_needs)` (180 người dùng)
* **Biểu đồ phân tán (Scatter Chart)**:
  - Dimension: `full_name` *(hiển thị toàn bộ 1.000 hồ sơ khách hàng; kết hợp bộ lọc `strategic_segment` ở đầu trang)*
  - Trục X: `SUM(total_spend)`
  - Trục Y: `SUM(negative_complaint_count)`
  - Góc phân tích: Khoanh vùng góc trên bên phải (`total_spend >= 20M`, `negative_complaint_count >= 2`) khi chọn lọc `High-Value at Risk` ở điều khiển phía trên. *(Ghi chú: Nếu dùng Power BI Desktop có thể kéo thêm `strategic_segment` vào Legend để tô màu đa chuỗi trực tiếp).*
* **Bảng hành động (Action Table)**:
  - Dimensions: `user_id`, `full_name`, `strategic_segment`, `latest_ai_recommendation`, `income_tier`
  - Metric: `SUM(total_spend)`.
