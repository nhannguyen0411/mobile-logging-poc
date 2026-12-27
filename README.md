# Mobile Logging PoC

Thử nghiệm gửi error log từ ứng dụng mobile về Elasticsearch bằng EDOT SDK và xem kết quả trên Kibana.

## 1. Mô hình PoC

```text
Mobile App (Native iOS / Flutter)
              ↓
   EDOT SDK (iOS / Android)
              ↓
    EDOT Gateway (Docker)
              ↓
 Elastic Cloud Managed OTLP
              ↓
       Elasticsearch
              ↓
           Kibana
```

Flutter gọi SDK ở tầng native thông qua MethodChannel: Swift trên iOS, Kotlin trên Android. API Key của Elastic Cloud chỉ được lưu tại Gateway, không nằm trong ứng dụng mobile.

## 2. Cấu hình Elastic Cloud

### 2.1. Lấy Managed OTLP endpoint

1. Đăng nhập [Elastic Cloud](https://cloud.elastic.co/) và tạo Elastic Cloud Hosted deployment (có thể dùng trial).
2. Mở deployment → **Manage** → **Application endpoints, cluster and component IDs**.
3. Tìm **Managed OTLP** và copy **Direct endpoint**.

Endpoint này dùng để gửi log từ Gateway lên Elastic Cloud, không phải URL truy cập Kibana.

### 2.2. Tạo API Key

Trong Kibana của deployment:

1. Vào **Stack Management → API keys → Create API key**.
2. Đặt tên `mobile-logging-poc-gateway`, thời hạn 10 ngày (như lần PoC).
3. Bật **Control security privileges**, nhập:

```json
{
  "otlp_writer": {
    "applications": [
      {
        "application": "apm",
        "resources": ["*"],
        "privileges": ["event:write"]
      }
    ]
  }
}
```

4. Tạo key và copy giá trị **Encoded**. Đây là API Key dùng để gửi log lên Managed OTLP.

### 2.3. Tạo file .env

Tạo file `edot-gateway/.env` với nội dung:

```dotenv
ELASTIC_OTLP_ENDPOINT=https://your-managed-otlp-endpoint
ELASTIC_API_KEY=your-encoded-api-key
```

| Biến | Lấy từ đâu? |
|---|---|
| `ELASTIC_OTLP_ENDPOINT` | Direct endpoint ở bước 2.1 |
| `ELASTIC_API_KEY` | Encoded API Key ở bước 2.2 |

Thay hai giá trị mẫu bằng giá trị thật. Không thêm tiền tố `ApiKey` vào giá trị key và không commit file `.env` lên GitHub.

## 3. Chạy EDOT Gateway

Mở Docker Desktop, sau đó tại thư mục gốc project:

```bash
cd edot-gateway
docker compose up -d
docker compose ps
docker compose logs --tail=50 edot-gateway
```

Gateway sử dụng image Elastic Agent 9.6.0 ở chế độ EDOT Collector.

| Nền tảng | Địa chỉ app gửi log đến |
|---|---|
| iOS Simulator | `http://127.0.0.1:4318` |
| Android Emulator | `http://10.0.2.2:4318` |

Đây là các địa chỉ local dùng để thử nghiệm trên simulator/emulator cùng máy Mac.

Khi muốn dừng Gateway, chạy từ thư mục `edot-gateway`:

```bash
docker compose stop
```

## 4. Chạy ứng dụng

Các project Native iOS và Flutter đã được tạo và tích hợp EDOT. Không cần chạy lại script tạo project.

### 4.1. Native iOS

Cần cài Xcode và iOS Simulator. Từ thư mục gốc project:

```bash
open mobile-app/mobile-logging-starter-kit/apps/NativeIOS/NativeIOS.xcodeproj
```

Chọn iOS Simulator trong Xcode, bấm Run rồi nhấn **Generate test error**.

### 4.2. Flutter (iOS và Android)

Cần Flutter SDK (PoC sử dụng FVM với Flutter 3.47.0), Xcode để chạy iOS hoặc Android Studio để chạy Android.

Từ thư mục gốc project:

```bash
cd mobile-app/mobile-logging-starter-kit/apps/flutter_poc
fvm use 3.47.0
fvm flutter pub get
fvm flutter devices
```

Mở iOS Simulator hoặc Android Emulator, chọn thiết bị tương ứng:

```bash
# iOS: thay IOS_SIMULATOR_ID bằng ID từ flutter devices
fvm flutter run -d IOS_SIMULATOR_ID

# Android: thay emulator-5554 nếu ID thiết bị khác
fvm flutter run -d emulator-5554
```

Nhấn **Generate test error**. Nếu console báo `Native log submission accepted`, log đã được chuyển tới native SDK. Kiểm tra Kibana để xác nhận log thực sự được nhận.

## 5. Xem log trên Kibana

Vào **Discover**, chọn **Last 15 minutes**, chuyển sang ES|QL và chạy:

```esql
FROM logs-*
| WHERE attributes.event.name IN ("ios.test.error", "flutter.ios.test.error", "flutter.android.test.error")
| KEEP @timestamp, service.name, severity_text, body.text, attributes.event.name
| SORT @timestamp DESC
```

Có thể đợi khoảng 30 giây rồi refresh. Log thử nghiệm có level `ERROR` và message `Mobile Logging PoC - Test Error`.

## 6. Kết quả PoC (26–27/12/2026)

### Khả năng gửi log

| Ứng dụng | SDK | Kết quả |
|---|---|---|
| Native iOS | EDOT iOS 2.4.0 | Thành công |
| Flutter iOS | MethodChannel + EDOT iOS 2.4.0 | Thành công |
| Flutter Android | MethodChannel + EDOT Android 1.11.0 | Thành công |
| Native Android | EDOT Android | Chưa thực hiện |
| React Native iOS / Android | Chưa tích hợp | Chưa thực hiện |

Cả ba trường hợp thành công đều đã xác nhận log xuất hiện trên Kibana.

### Dung lượng build trước và sau khi tích hợp SDK

| Ứng dụng / bản build | Trước | Sau | Tăng |
|---|---:|---:|---:|
| Native iOS – Debug Simulator (arm64) | 296 KiB | 47,20 MiB | ~46,91 MiB |
| Flutter iOS – Debug Simulator (arm64 + x86_64) | 138,90 MiB | 233,25 MiB | ~94,35 MiB |
| Flutter Android – Debug APK (arm64-v8a) | 73,48 MiB | 75,45 MiB | ~1,97 MiB |

- Flutter iOS tăng khoảng 94 MiB vì bản đo trên simulator chứa hai kiến trúc; phần binary tăng chủ yếu khoảng 47 MiB mỗi kiến trúc.
- Flutter Android tăng 2.069.695 bytes (~2,69%).
- Native iOS Release Simulator sau tích hợp: khoảng 30 MiB (chưa có số đo Release trước tích hợp).
- Các số liệu trên là kích thước build thử nghiệm, không phải dung lượng IPA/AAB hoặc dung lượng cài đặt thực tế trên điện thoại.

### Kết luận

Đã kiểm chứng được luồng gửi error log từ native iOS và Flutter (iOS/Android) qua EDOT Gateway tới Elastic Cloud. Có thể tiếp tục xây dựng Custom SDK dùng chung dựa trên SDK native.

Chưa kiểm chứng bảo mật cache, retry khi mất mạng, crash reporting hoặc dung lượng bản production. PoC chỉ dùng log giả lập, không sử dụng dữ liệu khách hàng thật.

## Tài liệu chính thức

- [Elastic Cloud – Managed OTLP và cấu hình API Key](https://www.elastic.co/docs/solutions/observability/get-started/opentelemetry/quickstart/ech/hosts_vms)
- [EDOT iOS](https://github.com/elastic/apm-agent-ios)
- [EDOT Android](https://www.elastic.co/docs/reference/opentelemetry/edot-sdks/android)
- [Flutter – Platform channels](https://docs.flutter.dev/platform-integration/platform-channels)
