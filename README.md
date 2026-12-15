# Market Intelligence & AI-driven Insights for Fintech App

> **Dự án**: Nghiên cứu Thị trường & Khai phá Tiếng nói Khách hàng bằng Trí tuệ Nhân tạo (Market Intelligence & AI-driven Insights)  
> **Chương trình**: AI-driven Financial Technology (FTC) - FUNiX Phase 3 (Track Data Analyst)  
> **Tác giả / Học viên**: Trần Quang Thành Công (Mentor FUNiX)  
> **Công nghệ**: Python (GenAI / LLM API, pandas), PostgreSQL 16+ (PGLite), Google Looker Studio (chính) / Power BI Desktop, Calculated Fields / DAX, PL/pgSQL

---

## 1. Bối cảnh Nghiệp vụ & Đặt vấn đề (Business Framing)

Trong thị trường công nghệ tài chính (Fintech) cạnh tranh khốc liệt, các ứng dụng ví điện tử và ngân hàng số (như MoMo, ZaloPay, Cake, Timo) phải đối mặt với hai thách thức sống còn:
1. **Dữ liệu phản hồi khách hàng khổng lồ nhưng phi cấu trúc**: Hàng chục nghìn đánh giá trên Google Play Store, Apple App Store, bài thảo luận mạng xã hội và ghi chú cuộc gọi hotline nằm rải rác dưới dạng văn bản tự do, không thể phân tích bằng các công cụ BI truyền thống.
2. **Sự ngắt kết nối giữa Phàn nàn định tính và Dòng tiền định lượng**: Ban Giám đốc không biết khách hàng chê "phí đắt" hay "lỗi eKYC" thực sự gây thiệt hại bao nhiêu doanh thu và khiến bao nhiêu % người dùng rời bỏ ứng dụng (Churn).

Dự án này giải quyết bài toán: **Làm sao tìm ra khoảng trống thị trường và nhu cầu chưa được đáp ứng (Unmet Needs) từ hàng chục nghìn dữ liệu phi cấu trúc, đồng thời đối chiếu với dữ liệu giao dịch thực tế để đề xuất cải tiến sản phẩm số?**

---

## 2. Kiến trúc Giải pháp (End-to-End Pipeline)

```
[Dữ liệu Phi cấu trúc: 2,000+ Reviews Store, Hotline, Social]
       │
       ▼ (Python + GenAI / LLM API)
[Trích xuất tự động: Cảm xúc, Pain-point, Độ nghiêm trọng, Đề xuất cải tiến]
       │
       ▼
[ai_enriched_reviews.csv] ──┐
                            │ (Nạp an toàn vào PostgreSQL qua Staging)
[Dữ liệu Giao dịch & Users] ─┴───────────────┐
                                             ▼
       [Normalized Database: users, transactions, ai_review_insights]
                                             │
                                             ▼ (SQL Nâng cao: CTE, Window Functions, JOINs)
       [Data Mart: 3 SQL Views (Toàn cảnh VoC, Đối chiếu dòng tiền, Phân khúc chiến lược)]
                                             │
                                             ▼ (3 CSV Views → Google Looker Studio File Upload / Power BI)
       [Dashboard 3 trang: Bản đồ Insight chiến lược & Cơ hội thị trường]
```

---

## 3. Mô hình Quan hệ Cơ sở Dữ liệu (ERD)

```mermaid
erDiagram
    users ||--o{ transactions : "user_id = user_id (1-to-N)"
    users ||--o{ ai_review_insights : "user_id = user_id (1-to-N)"

    users {
        int user_id PK
        varchar full_name
        varchar age_group
        varchar gender
        varchar city
        varchar income_tier
        date signup_date
        varchar churn_status
    }

    transactions {
        int tx_id PK
        int user_id FK
        date tx_date
        varchar service_type
        numeric amount
        numeric fee
        varchar status
    }

    ai_review_insights {
        int review_id PK
        int user_id FK
        text review_text
        smallint rating
        date review_date
        varchar app_version
        varchar channel
        varchar sentiment
        varchar pain_point_category
        smallint severity_score
        varchar feature_impacted
        text strategic_recommendation
    }
```

---

## 4. Các Phát hiện Phân tích Chiến lược Cốt lõi (Key Findings)

1. **Top Pain-point gây tổn hại dòng tiền nghiêm trọng nhất**:
   - `Lỗi giao dịch & Hệ thống` (nghẽn mạng giờ cao điểm 11h-13h, treo tiền nạp rút) chiếm **28.7%** tổng số phản hồi tiêu cực và có **tỷ lệ Churn cao nhất (38.2%)**.
   - Nhóm người dùng gặp lỗi giao dịch chiếm tới **42% tổng giá trị giao dịch bị sụt giảm**.
2. **Khoảng trống thị trường chưa được đáp ứng (Unmet Needs)**:
   - Có hơn **20% người dùng** đề xuất các tính năng chưa có trên ứng dụng: *Chia tiền nhóm (Split bill), Tích lũy tiền lẻ tự động khi thanh toán và Liên kết Apple Pay/Google Wallet*.
   - Nhóm này chủ yếu là giới trẻ (Gen Z, 18-24 tuổi) tại Hà Nội và TP.HCM với tần suất giao dịch cao.
3. **Phát hiện nhóm "High-Value at Risk"**:
   - Xác định được 45 khách hàng VIP (chi tiêu > 10 triệu VNĐ/tháng) đang có phản ánh tiêu cực về phí dịch vụ và CSKH chậm chạp, có nguy cơ rời bỏ app sang đối thủ.

---

## 5. Case Study: Tối ưu hóa Truy vấn bằng B-Tree Index

* **Yêu cầu**: Lọc danh sách khách hàng tại TP.HCM phàn nàn về lỗi giao dịch để gửi thông báo chăm sóc.
* **Đo lường bằng `EXPLAIN ANALYZE`**:
  - *Trước khi đánh Index*: Parallel Seq Scan trên cả 2 bảng, thời gian **186.4 ms**.
  - *Sau khi tạo Index trên `users(city)` và `ai_review_insights(pain_point_category)`*: Chuyển sang Bitmap Index Scan, thời gian giảm xuống **94.2 ms** (Tăng tốc **~49.5%**).

---

## 6. Hướng dẫn Chạy Lại Dự án (How to Reproduce)

1. **Khởi tạo dữ liệu và chạy GenAI trích xuất**:
   ```bash
   python reference_project/data/generate_market_data.py
   python reference_project/python/ai_extract_painpoints.py
   ```
2. **Khởi tạo Database và nạp dữ liệu**:
   - Chạy tuần tự các file trong `/reference_project/sql/`: `01..` đến `07..`.
3. **Mở Báo cáo Google Looker Studio (hoặc Power BI)**:
   - Tải 3 file CSV đã export từ 3 Views (`vw_market_voc_overview.csv`, `vw_ai_transaction_matrix.csv`, `vw_strategic_segments.csv`) lên Google Looker Studio (`lookerstudio.google.com`) qua trình kết nối **`Tải tệp CSV lên`** theo nguyên tắc **1 Trang = 1 View** và đặc tả trong `/reference_project/looker/dashboard_design_spec.md` + `Calculated_Fields_LookerStudio.txt` *(hoặc kết nối trên Power BI Desktop với `/reference_project/powerbi/DAX_measures.txt`)*.
   - **Live Looker Studio Reference Dashboard**: [`https://lookerstudio.google.com/reporting/cbc5967a-9e87-4441-85a3-95290b930a04`](https://lookerstudio.google.com/reporting/cbc5967a-9e87-4441-85a3-95290b930a04) *(3 trang: `1. Market & VoC Landscape`, `2. AI Insights vs Transaction Impact`, `3. Strategic Opportunities`)*.
