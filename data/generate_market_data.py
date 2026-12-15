import os
import csv
import random
from datetime import date, timedelta

# Generates realistic Fintech Market Intelligence dataset with embedded business patterns:
# 1. app_reviews.csv (2,000 rows: 39.0% 1-star, 19.0% 2-star -> 58.0% negative; version drift at v3.4.0)
# 2. users.csv (1,000 rows: exactly 22.00% Baseline Churn Rate, correlated with pain-points)
# 3. transactions.csv (6,000 rows: 10.50% overall Failed rate, higher for users with system complaints)

def generate_fintech_dataset(base_dir=None):
    if base_dir is None:
        script_dir = os.path.dirname(os.path.abspath(__file__))
        base_dir = script_dir if os.path.basename(script_dir) == "data" else os.path.join(script_dir, "data")
    os.makedirs(base_dir, exist_ok=True)

    random.seed(42)
    start_date = date(2025, 1, 1)

    cities = ['Hà Nội', 'TP. Hồ Chí Minh', 'Đà Nẵng', 'Hải Phòng', 'Cần Thơ', 'Bình Dương']
    age_groups = ['18-24', '25-34', '35-44', '45+']
    income_tiers = ['Thấp (<10M)', 'Trung bình (10-25M)', 'Khá (25-50M)', 'Cao (>50M)']

    # 1. Generate users.csv (1,000 users: user_id 1001..2000)
    # Cohorts:
    # - 1001..1350 (350 users): System & CSKH pain-point cohort -> 134 churned (38.29%)
    # - 1351..1550 (200 users): Fee pain-point cohort -> 50 churned (25.00%)
    # - 1551..1680 (130 users): eKYC pain-point cohort -> 26 churned (20.00%)
    # - 1681..1860 (180 users): Unmet Needs cohort -> 6 churned (3.33%)
    # - 1861..2000 (140 users): Positive experience cohort -> 4 churned (2.86%)
    # Total churned = 134 + 50 + 26 + 6 + 4 = 220 / 1000 (22.00%)
    users = []
    user_rows = []
    user_headers = ['user_id', 'full_name', 'age_group', 'gender', 'city', 'income_tier', 'signup_date', 'churn_status']

    for uid in range(1001, 2001):
        signup = start_date + timedelta(days=random.randint(0, 180))
        if 1001 <= uid <= 1350:
            churn = 'Yes' if (uid - 1001) < 134 else 'No'
        elif 1351 <= uid <= 1550:
            churn = 'Yes' if (uid - 1351) < 50 else 'No'
        elif 1551 <= uid <= 1680:
            churn = 'Yes' if (uid - 1551) < 26 else 'No'
        elif 1681 <= uid <= 1860:
            churn = 'Yes' if (uid - 1681) < 6 else 'No'
        else:
            churn = 'Yes' if (uid - 1861) < 4 else 'No'

        city = random.choices(cities, weights=[35, 40, 10, 5, 5, 5])[0]
        age = random.choices(age_groups, weights=[30, 45, 15, 10])[0]
        income = random.choices(income_tiers, weights=[25, 50, 20, 5])[0]

        # Ensure user_id 1005 is a flagship VIP High-Value at Risk profile in TP. Hồ Chí Minh for stored function & index demo
        if uid == 1005:
            city = 'TP. Hồ Chí Minh'
            age = '25-34'
            income = 'Cao (>50M)'
            churn = 'Yes'

        u = {
            'user_id': uid,
            'full_name': f"Khách hàng {uid}",
            'age_group': age,
            'gender': random.choice(['Nam', 'Nữ']),
            'city': city,
            'income_tier': income,
            'signup_date': signup.strftime('%Y-%m-%d'),
            'churn_status': churn
        }
        users.append(u)
        user_rows.append([u[k] for k in user_headers])

    with open(os.path.join(base_dir, "users.csv"), 'w', newline='', encoding='utf-8') as f:
        w = csv.writer(f)
        w.writerow(user_headers)
        w.writerows(user_rows)

    # 2. Generate transactions.csv (6,000 transactions: 6 per user)
    # Exact status totals: 5,250 Success (87.50%), 630 Failed (10.50%), 120 Pending (2.00%)
    services = ['Chuyển tiền', 'Thanh toán hóa đơn', 'Nạp/Rút ví', 'Tiết kiệm tích lũy', 'Vay tiêu dùng nhanh']
    tx_headers = ['tx_id', 'user_id', 'tx_date', 'service_type', 'amount', 'fee', 'status']

    def build_status_pool(n_total, n_failed, n_pending):
        pool = ['Failed'] * n_failed + ['Pending'] * n_pending + ['Success'] * (n_total - n_failed - n_pending)
        random.shuffle(pool)
        return pool

    pool_c1 = build_status_pool(350 * 6, 389, 42)  # 18.52% Failed
    pool_c2 = build_status_pool(200 * 6, 102, 24)  # 8.50% Failed
    pool_c3 = build_status_pool(130 * 6, 62, 16)   # 7.95% Failed
    pool_c4 = build_status_pool(180 * 6, 49, 21)   # 4.54% Failed
    pool_c5 = build_status_pool(140 * 6, 28, 17)   # 3.33% Failed
    all_statuses = pool_c1 + pool_c2 + pool_c3 + pool_c4 + pool_c5

    tx_rows = []
    tx_id_counter = 50001
    status_idx = 0

    for u in users:
        uid = u['user_id']
        is_vip = (uid == 1005) or (uid % 5 == 0)
        for j in range(6):
            days_offset = random.randint(0, 300)
            tx_d = start_date + timedelta(days=days_offset)
            srv = random.choice(services)
            if is_vip:
                amt = round(random.choice([3000000, 5000000, 10000000]), 2)
                fee = round(amt * 0.005, 2) if srv in ['Thanh toán hóa đơn', 'Vay tiêu dùng nhanh'] else 0.0
            else:
                if srv == 'Chuyển tiền':
                    amt = round(random.choice([50000, 100000, 200000, 500000, 1000000]), 2)
                    fee = 0.0
                elif srv == 'Thanh toán hóa đơn':
                    amt = round(random.uniform(150000, 1500000), 2)
                    fee = round(amt * 0.005, 2)
                elif srv == 'Nạp/Rút ví':
                    amt = round(random.choice([100000, 300000, 500000, 1000000]), 2)
                    fee = 1100.0 if amt > 500000 else 0.0
                elif srv == 'Tiết kiệm tích lũy':
                    amt = round(random.choice([500000, 1000000, 2000000]), 2)
                    fee = 0.0
                else:
                    amt = round(random.choice([1000000, 2000000, 3000000]), 2)
                    fee = round(amt * 0.02, 2)

            st = all_statuses[status_idx]
            status_idx += 1
            tx_rows.append([tx_id_counter, uid, tx_d.strftime('%Y-%m-%d'), srv, amt, fee, st])
            tx_id_counter += 1

    with open(os.path.join(base_dir, "transactions.csv"), 'w', newline='', encoding='utf-8') as f:
        w = csv.writer(f)
        w.writerow(tx_headers)
        w.writerows(tx_rows)

    # 3. Generate app_reviews.csv (2,000 reviews)
    # Exact category distribution:
    # - Lỗi giao dịch & Hệ thống: 575 (425 rate 1, 150 rate 2)
    # - Nhu cầu tính năng mới (Unmet Needs): 414 (414 rate 4)
    # - Phí dịch vụ & Chi phí ẩn: 322 (140 rate 1, 116 rate 2, 66 rate 3)
    # - Trải nghiệm tích cực: 290 (290 rate 5)
    # - Trải nghiệm eKYC & Đăng nhập: 220 (80 rate 1, 70 rate 2, 70 rate 3)
    # - Chăm sóc khách hàng: 179 (135 rate 1, 44 rate 2)
    # Total Rating distribution: 1->780 (39.0%), 2->380 (19.0%), 3->136 (6.8%), 4->414 (20.7%), 5->290 (14.5%)
    templates_by_cat = {
        'Lỗi giao dịch & Hệ thống': [
            "Chuyển tiền vào tài khoản người khác bị trừ tiền nhưng bên kia không nhận được. Tiền treo 3 ngày chưa hoàn!",
            "Cứ đến khung giờ cao điểm 11h-13h là app bị nghẽn mạng, quay vòng vòng không quét được mã QR thanh toán.",
            "Thanh toán tiền điện bị báo lỗi nhưng tài khoản vẫn trừ tiền hai lần liên tiếp. Quá tệ!",
            "App hay bị văng khi đang xác nhận OTP chuyển khoản ngân hàng."
        ],
        'Phí dịch vụ & Chi phí ẩn': [
            "Ứng dụng tự nhiên trừ phí duy trì không thông báo rõ ràng, phí chuyển tiền ngoài hệ thống quá đắt!",
            "Rút tiền về ngân hàng liên kết bị tính phí cao hơn đối thủ Momo và ZaloPay. Cần xem lại chính sách phí.",
            "Biểu phí mập mờ, nạp tiền vào ví thì miễn phí nhưng chuyển đi lại cắt phế quá nhiều."
        ],
        'Trải nghiệm eKYC & Đăng nhập': [
            "Xác thực khuôn mặt eKYC quét mãi không được, toàn báo không khớp CCCD dù ánh sáng rất tốt.",
            "Mỗi lần cập nhật bản mới lại bắt đăng nhập lại từ đầu và quét sinh trắc học rất phiền toái.",
            "Quét NFC căn cước công dân gắn chip toàn bị mất kết nối giữa chừng, làm mất cả buổi sáng không định danh được."
        ],
        'Chăm sóc khách hàng': [
            "Gọi tổng đài hotline 1900 mất cả tiếng đồng hồ không gặp được nhân viên trực tiếp, toàn bot trả lời tự động.",
            "Gửi khiếu nại qua CSKH 5 ngày không có phản hồi nào, dịch vụ hỗ trợ quá chậm chạp."
        ],
        'Nhu cầu tính năng mới (Unmet Needs)': [
            "Mong app sớm bổ sung tính năng chia tiền nhóm bill ăn uống và tự động nhắc nợ giống bên Cake.",
            "Cần có thêm gói tiết kiệm mục tiêu và tích lũy lẻ tiền thừa khi thanh toán hàng ngày.",
            "App nên có thêm liên kết ngân hàng quốc tế và hỗ trợ thanh toán bằng Apple Pay/Google Wallet.",
            "Nên có tính năng quản lý chi tiêu cá nhân thông minh, tự động phân loại hóa đơn mua sắm."
        ],
        'Trải nghiệm tích cực': [
            "Giao diện mượt mà, chuyển tiền 24/7 rất nhanh chóng và tiện lợi.",
            "Nhiều voucher hoàn tiền và khuyến mãi khi thanh toán điện nước. Đánh giá 5 sao!",
            "Ứng dụng rất ổn định, chuyển tiền xuyên suốt giờ cao điểm vẫn mượt mà, tin tưởng sử dụng lâu dài.",
            "Tính năng quét mã QR VietQR rất nhạy và nhanh gọn."
        ]
    }

    channels = ['Google Play Store', 'Apple App Store', 'Hotline Call Log', 'Social Media']
    raw_specs = []

    def add_specs(cat, ratings_list, versions_list, uid_start, uid_end):
        uids = list(range(uid_start, uid_end + 1))
        for i in range(len(ratings_list)):
            uid = uids[i % len(uids)]
            text = random.choice(templates_by_cat[cat])
            raw_specs.append((uid, text, ratings_list[i], versions_list[i]))

    # 1. Lỗi giao dịch & Hệ thống (575 rows)
    add_specs(
        'Lỗi giao dịch & Hệ thống',
        [1]*425 + [2]*150,
        ['v3.1.0']*100 + ['v3.2.0']*95 + ['v3.3.0']*100 + ['v3.4.0']*210 + ['v3.5.0']*70,
        1001, 1350
    )
    # 2. Chăm sóc khách hàng (179 rows)
    add_specs(
        'Chăm sóc khách hàng',
        [1]*135 + [2]*44,
        ['v3.1.0']*35 + ['v3.2.0']*35 + ['v3.3.0']*34 + ['v3.4.0']*55 + ['v3.5.0']*20,
        1267, 1445
    )
    # 3. Phí dịch vụ & Chi phí ẩn (322 rows)
    add_specs(
        'Phí dịch vụ & Chi phí ẩn',
        [1]*140 + [2]*116 + [3]*66,
        ['v3.1.0']*65 + ['v3.2.0']*65 + ['v3.3.0']*66 + ['v3.4.0']*66 + ['v3.5.0']*60,
        1351, 1550
    )
    # 4. Trải nghiệm eKYC & Đăng nhập (220 rows)
    add_specs(
        'Trải nghiệm eKYC & Đăng nhập',
        [1]*80 + [2]*70 + [3]*70,
        ['v3.1.0']*35 + ['v3.2.0']*35 + ['v3.3.0']*35 + ['v3.4.0']*95 + ['v3.5.0']*20,
        1551, 1680
    )
    # 5. Nhu cầu tính năng mới (Unmet Needs) (414 rows)
    add_specs(
        'Nhu cầu tính năng mới (Unmet Needs)',
        [4]*414,
        ['v3.1.0']*85 + ['v3.2.0']*85 + ['v3.3.0']*85 + ['v3.4.0']*44 + ['v3.5.0']*115,
        1681, 1860
    )
    # 6. Trải nghiệm tích cực (290 rows)
    add_specs(
        'Trải nghiệm tích cực',
        [5]*290,
        ['v3.1.0']*60 + ['v3.2.0']*60 + ['v3.3.0']*60 + ['v3.4.0']*20 + ['v3.5.0']*90,
        1861, 2000
    )

    random.shuffle(raw_specs)

    review_headers = ['review_id', 'user_id', 'review_text', 'rating', 'review_date', 'app_version', 'channel']
    review_rows = []
    for idx, (uid, text, rating, ver) in enumerate(raw_specs):
        rid = 20001 + idx
        rev_d = start_date + timedelta(days=random.randint(30, 330))
        ch = random.choices(channels, weights=[45, 35, 12, 8])[0]
        review_rows.append([rid, uid, text, rating, rev_d.strftime('%Y-%m-%d'), ver, ch])

    with open(os.path.join(base_dir, "app_reviews.csv"), 'w', newline='', encoding='utf-8') as f:
        w = csv.writer(f)
        w.writerow(review_headers)
        w.writerows(review_rows)

    print(f"Generated successfully in '{base_dir}':")
    print(f"- users.csv ({len(user_rows):,} rows)")
    print(f"- transactions.csv ({len(tx_rows):,} rows)")
    print(f"- app_reviews.csv ({len(review_rows):,} rows)")

if __name__ == '__main__':
    generate_fintech_dataset()
