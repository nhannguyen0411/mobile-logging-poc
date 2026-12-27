# Mobile Logging PoC

Proof of Concept (PoC) cho giải pháp centralized mobile error logging sử dụng **Elastic Distribution of OpenTelemetry (EDOT)**, EDOT Gateway, Elastic Cloud Hosted và Kibana.

**Cập nhật:** 27/12/2026.

## 1. Mục tiêu và phạm vi

- Kiểm chứng khả năng ghi và gửi manual error logs từ ứng dụng mobile đến Elasticsearch, sau đó truy vấn trên Kibana.
- Tích hợp EDOT iOS và EDOT Android ở tầng native; kiểm chứng hướng sử dụng native bridge cho ứng dụng Flutter và React Native, tiến tới xây dựng Custom SDK dùng chung.
- Đo mức tăng dung lượng ứng dụng trước và sau khi tích hợp SDK.
- Ghi nhận hành vi disk buffering để lên kế hoạch kiểm thử reliability và bảo mật ở giai đoạn tiếp theo.

PoC chỉ sử dụng dữ liệu giả lập với message `Mobile Logging PoC - Test Error`. Không thu thập dữ liệu khách hàng, request/response payload, token hoặc dữ liệu giao dịch thật. Không đánh giá toàn bộ chức năng RUM/APM, crash reporting tự động, traces hay metrics.

## 2. Kiến trúc

```mermaid
flowchart TD
    NI["Native iOS (SwiftUI)"] --> I["EDOT iOS"]
    F["Flutter (Dart)"] --> M["MethodChannel"]
    M --> I
    M --> A["EDOT Android"]
    I -->|"OTLP/HTTP 127.0.0.1:4318"| G["EDOT Gateway (local Docker)"]
    A -->|"OTLP/HTTP 10.0.2.2:4318"| G
    G -->|"OTLP / HTTPS + ingest API key"| C["Elastic Cloud Managed OTLP"]
    C --> E["Elasticsearch"]
    E --> K["Kibana"]
```

- Gateway chạy local trên Mac, lắng nghe OTLP/gRPC (4317) và OTLP/HTTP (4318); host ports được bind vào `127.0.0.1`.
- iOS Simulator gửi về `http://127.0.0.1:4318`.
- Android Emulator gửi về `http://10.0.2.2:4318` — địa chỉ đặc biệt truy cập host loopback.
- Gateway giữ API Key dùng để gửi telemetry tới Managed OTLP. Không nhúng API Key của Elastic Cloud vào mobile app.
- Managed OTLP là endpoint ingest của Elastic Cloud; không phải URL REST API của Elasticsearch hay Kibana.
- Native Android standalone và React Native chưa được tích hợp tại thời điểm này. Android native bridge đã hoạt động **bên trong Flutter**.

HTTP cleartext và receiver không yêu cầu xác thực ở local chỉ phục vụ PoC với simulator/emulator. Mô hình production cần thiết kế riêng WAF/API Gateway, app verification, authentication, TLS, rate limiting và kiểm soát dữ liệu.

## 3. Cấu trúc repository

```text
mobile-logging-poc/
├── README.md
├── .gitignore
├── edot-gateway/
│   ├── .env                   # Tự tạo local, KHÔNG commit
│   ├── .gitignore
│   ├── docker-compose.yml
│   └── otel-collector.yml
└── mobile-app/
    └── mobile-logging-starter-kit/
        ├── README.md          # Hướng dẫn baseline gốc
        ├── setup.sh
        ├── sources/           # Baseline templates
        ├── tests/
        └── apps/
            ├── NativeIOS/
            └── flutter_poc/
```

Xem [starter-kit README](mobile-app/mobile-logging-starter-kit/README.md) để biết cách tạo các project baseline bằng công cụ chính thức của từng nền tảng. Không chạy lại `setup.sh apply ios` hoặc `setup.sh apply flutter` trên các app đã tích hợp nếu không chủ ý thay đổi màn hình hiện tại.

## 4. Môi trường PoC

| Thành phần | Phiên bản / cấu hình đã sử dụng |
| --- | --- |
| macOS | 27.3, Apple Silicon arm64 |
| Docker Desktop / Engine | 4.103.0 / 29.10.2 |
| Docker Compose | 5.8.1 |
| EDOT Gateway image | `docker.elastic.co/elastic-agent/elastic-agent:9.6.0` |
| Elastic Cloud | Hosted deployment, tài khoản trial |
| Xcode | 27.3 |
| iOS Simulator | iPhone 18 Pro, iOS 27.3 |
| EDOT iOS | 2.4.0, Swift Package `elastic/apm-agent-ios`, product `ElasticApm` |
| Flutter | 3.47.0, quản lý qua FVM |
| Dart | 3.13.0 |
| Android Emulator | Pixel 9, Android 17 (API 37), arm64-v8a |
| Android Gradle Plugin | 9.1.0 |
| Kotlin | 2.4.0 |
| Java / JDK | JVM target 17, Android Studio JDK 21 |
| EDOT Android | 1.11.0, Gradle plugin `co.elastic.otel.android.agent` |

Các phiên bản trên là môi trường đã được ghi nhận trong PoC, không phải bộ min requirements chung của mọi EDOT release.

## 5. Thiết lập Elastic Cloud và file .env

### 5.1. Tạo Elastic Cloud Hosted deployment

1. Đăng nhập [Elastic Cloud Console](https://cloud.elastic.co/).
2. Tạo **Elastic Cloud Hosted** deployment hoặc sử dụng deployment hiện có (chọn phiên bản hỗ trợ Managed OTLP; theo tài liệu Elastic, Hosted yêu cầu deployment từ 9.0). Kiểm tra quyền sử dụng, trial và chi phí trước khi tạo.
3. Chờ Elasticsearch và Kibana sẵn sàng.
4. Trong Hosted deployments, chọn deployment → **Manage** → **Application endpoints, cluster and component IDs** → **Managed OTLP**.
5. Copy **Direct endpoint**. Đây là giá trị của `ELASTIC_OTLP_ENDPOINT`.

Có thể lấy endpoint thông qua hướng dẫn OpenTelemetry trong Kibana **Add data** nếu dùng UI mới. Không lấy URL Elasticsearch hay Kibana để điền vào biến này.

### 5.2. Tạo API Key cho Managed OTLP

Có thể tạo ingest key bằng hướng dẫn OpenTelemetry trong Kibana, hoặc:

1. Mở Kibana của đúng deployment.
2. Vào **Stack Management → API keys → Create API key**.
3. Đặt tên, ví dụ `mobile-logging-poc-gateway`.
4. Chọn thời gian hết hạn phù hợp (trong PoC đã chọn 10 ngày).
5. Bật **Control security privileges** và cấu hình role descriptor sau theo tài liệu chính thức của Elastic:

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

6. Tạo key và copy giá trị **Encoded** ngay khi được hiển thị. Đây là giá trị của `ELASTIC_API_KEY`.

Managed OTLP xác thực bằng application privilege `apm/event:write`. Không cấp quyền superuser, read/admin không cần thiết. Không dùng API key chứa quyền rộng của tài khoản quản trị.

Nếu lấy key từ hướng dẫn `Authorization=ApiKey ...`, chỉ copy phần encoded key phía sau `ApiKey ` khi exporter đã cấu hình sẵn tiền tố.

### 5.3. Tạo file edot-gateway/.env

Hai biến thực tế mà project sử dụng:

| Biến | Ý nghĩa | Nguồn lấy giá trị |
| --- | --- | --- |
| `ELASTIC_OTLP_ENDPOINT` | Endpoint HTTPS tiếp nhận telemetry của Managed OTLP | Elastic Cloud Console → Hosted deployment → Manage → Managed OTLP → Direct endpoint |
| `ELASTIC_API_KEY` | Encoded API key dành cho OTLP ingest | Kibana → Stack Management → API keys → Create API key; hoặc OpenTelemetry Add data |

Từ thư mục gốc repository:

```bash
cd edot-gateway
# Nếu chưa có .env, tạo file mới; giữ nguyên file hiện có.
test -e .env || (umask 077; touch .env)
chmod 600 .env
```

Mở file `.env` và điền:

```dotenv
ELASTIC_OTLP_ENDPOINT=https://replace-with-your-managed-otlp-endpoint
ELASTIC_API_KEY=replace-with-your-encoded-ingest-api-key
```

Hai giá trị phía trên là **placeholder**, phải thay bằng giá trị thật lấy ở bước 5.1 và 5.2. Giữ đúng base endpoint do Elastic cung cấp; nếu OTLP/HTTP exporter tự bổ sung đường dẫn signal, không tự thêm `/v1/logs`. Với header dạng `Authorization: ApiKey ${env:ELASTIC_API_KEY}` hoặc cách tham chiếu biến tương đương, không lặp thêm tiền tố `ApiKey` vào biến.

Docker Compose và collector configuration sử dụng các biến môi trường này. Giữ nguyên `docker-compose.yml` và `otel-collector.yml` của PoC; không hardcode endpoint/key thật vào YAML hoặc source mobile.

**Bảo mật:** `.env` không được commit lên GitHub, kể cả repository Private. Không in file này hoặc chia sẻ kết quả `docker compose config` đã resolve secrets. Nếu key bị lộ hoặc hết hạn, thu hồi/tạo key mới, cập nhật .env local và recreate gateway.

Tài liệu tham khảo:
- [Elastic – Send OTLP data to Elastic Cloud](https://www.elastic.co/docs/solutions/observability/get-started/quickstart-elastic-cloud-otel-endpoint)
- [Elastic Cloud Hosted – Docker quickstart, endpoint và API key](https://www.elastic.co/docs/solutions/observability/get-started/opentelemetry/quickstart/ech/docker)

## 6. Chạy EDOT Gateway

Mở Docker Desktop. Tại thư mục `edot-gateway`:

```bash
docker compose config --quiet

docker compose run --rm --no-deps edot-gateway \
  validate --config /etc/otel-collector.yml

docker compose up -d
docker compose ps
docker compose logs --tail=50 edot-gateway
```

Khi Collector khởi động thành công, log sẽ báo các OTLP receivers sẵn sàng xử lý dữ liệu. Điều này chưa chứng minh log đã tới Elasticsearch; cần test gửi và kiểm tra Kibana.

Dừng gateway khi tạm nghỉ:

```bash
docker compose stop
docker compose ps -a
```

Khởi động lại:

```bash
docker compose up -d
```

Nếu vừa sửa .env, recreate container để nạp cấu hình mới:

```bash
docker compose up -d --force-recreate edot-gateway
```

Dừng Docker local không tự dừng hoặc xóa Elastic Cloud Hosted deployment.

## 7. Chạy ứng dụng mobile

### 7.1. Native iOS

Từ thư mục gốc repository:

```bash
cd mobile-app/mobile-logging-starter-kit
open apps/NativeIOS/NativeIOS.xcodeproj
```

Trong Xcode chọn iOS Simulator, resolve Swift Package Manager dependencies nếu được yêu cầu và Run (Cmd+R). Nhấn **Generate test error** vài lần.

- EDOT iOS: 2.4.0.
- `service.name`: `NativeIOS`.
- Event: `ios.test.error`.
- Native SDK gửi OTLP/HTTP đến gateway local trên cổng 4318.

### 7.2. Flutter (iOS và Android)

Từ thư mục gốc repository:

```bash
cd mobile-app/mobile-logging-starter-kit/apps/flutter_poc
fvm use 3.47.0
fvm flutter pub get
fvm flutter devices
```

Khởi động iOS Simulator hoặc Android Emulator, sau đó chạy một trong hai:

```bash
# iOS: thay UUID bằng ID hiển thị trong flutter devices
fvm flutter run -d YOUR_IOS_SIMULATOR_ID

# Android: dùng ID emulator thực tế
fvm flutter run -d emulator-5554
```

Nhấn **Generate test error**. Dart gọi cùng một MethodChannel cho cả hai nền tảng:

| Thông tin | Giá trị |
| --- | --- |
| Channel | `com.example.mobilelogging/logging` |
| Method | `logError` |
| Argument | `message` (message lỗi giả lập) |

| Nền tảng | Native implementation | EDOT | Event |
| --- | --- | --- | --- |
| iOS | `ios/Runner/AppDelegate.swift` | 2.4.0 | `flutter.ios.test.error` |
| Android | `MainActivity.kt`, `PocApplication.kt` | 1.11.0 | `flutter.android.test.error` |

Android dùng BatchLogRecordProcessor, không xuất traces/metrics qua processor/reader đã cấu hình; chưa cài plugin OkHttp hoặc crash reporting bổ sung. Android Debug network security chỉ cho phép HTTP đến gateway local. Bản Debug/Simulator là cấu hình thử nghiệm, không phải production.

Kết quả terminal mong đợi:

```text
[ERROR] MobileLoggingPoC: Mobile Logging PoC - Test Error
[EDOT] Native log submission accepted
```

`accepted` nghĩa là native Logs API đã được gọi thành công, chưa phải xác nhận log đã tới Elasticsearch. Dùng Kibana để xác nhận end-to-end.

### 7.3. Kiểm tra trên Kibana

Vào **Discover → ES|QL**, chọn khoảng thời gian Last 15 minutes, chạy:

```esql
FROM logs-*
| WHERE service.name == "FlutterPoC-Android"
| KEEP @timestamp, service.name, severity_text, severity_number,
       body.text, attributes.event.name, attributes.poc.platform,
       attributes.poc.framework, attributes.poc.source
| SORT @timestamp DESC
```

Để xem Native iOS, thay filter thành `service.name == "NativeIOS"`. Để xem Flutter iOS, có thể lọc `attributes.event.name == "flutter.ios.test.error"`. Nếu deployment dùng data stream khác, chọn đúng data view hoặc index pattern của log đã nhận.

Log thử nghiệm có severity ERROR (severity number 17), body là `Mobile Logging PoC - Test Error`. Nếu không xuất hiện, kiểm tra thời gian, gateway status, endpoint, SDK logcat/console và API key còn hiệu lực.

## 8. Kết quả PoC (26–27/12/2026)

### 8.1. Khả năng gửi log end-to-end

| Thành phần | SDK / cơ chế | Kết quả |
| --- | --- | --- |
| EDOT Gateway → Elastic Cloud → Kibana | OTLP/HTTP, local test payload | ✅ Thành công |
| Native iOS | EDOT iOS 2.4.0 | ✅ Thành công |
| Native Android standalone | EDOT Android | ⏳ Chưa thực hiện |
| Flutter – iOS | MethodChannel → Swift → EDOT iOS 2.4.0 | ✅ Thành công |
| Flutter – Android | MethodChannel → Kotlin → EDOT Android 1.11.0 | ✅ Thành công |
| React Native – iOS | Chưa tích hợp | ⏳ Chưa thực hiện |
| React Native – Android | Chưa tích hợp | ⏳ Chưa thực hiện |

Native iOS đã build Debug thành công và thử thêm Release Simulator với cờ EDOT_POC; user xác nhận log hiển thị trên Kibana. Flutter Android đã build thành công với AGP 9.1.0 và Kotlin 2.4.0.

### 8.2. Dung lượng trước và sau tích hợp EDOT

| Ứng dụng / build | Architecture | Baseline | Sau tích hợp | Chênh lệch |
| --- | --- | ---: | ---: | ---: |
| Native iOS Debug Simulator (.app) | arm64 | 296 KiB (~0,29 MiB) | 48.328 KiB (~47,20 MiB) | ~46,91 MiB |
| Native iOS Release Simulator (.app) | arm64 theo simulator destination | Chưa đo | ~30 MiB | Chưa đủ baseline |
| Flutter iOS Debug Simulator (.app) | x86_64 + arm64 | 142.232 KiB (138,90 MiB) | 238.844 KiB (233,25 MiB) | +94,35 MiB (+67,93%) |
| Flutter Android Debug APK | arm64-v8a | 77.047.253 bytes (73,48 MiB) | 79.116.948 bytes (75,45 MiB) | **+1,97 MiB (+2,69%)** |

**Flutter iOS:** phần tăng chủ yếu nằm trong `Runner.debug.dylib`, với hai slices quan sát được bằng lipo:

- x86_64: 49.775.760 bytes (~47,47 MiB).
- arm64: 49.105.584 bytes (~46,83 MiB).

Native iOS Debug chỉ chứa arm64. Vì vậy mức tăng của universal simulator build Flutter iOS không đại diện cho dung lượng IPA production.

**Flutter Android:** build cùng cấu hình `--debug --target-platform android-arm64` trước và sau tích hợp; xác nhận APK chỉ chứa arm64-v8a. Mức tăng chính xác là **2.069.695 bytes (1,97 MiB)**, tương đương **2,69%**. Đây là chênh lệch toàn bộ tích hợp (SDK, bridge và cấu hình, gồm thay đổi minSdk tối thiểu 26), không phải dung lượng riêng của SDK.

### 8.3. Cách đo lại

Native iOS: dùng `xcodebuild` với scheme NativeIOS, Debug iOS Simulator, `-derivedDataPath .build/NativeIOS`, rồi đo thư mục NativeIOS.app.

Flutter, tại `apps/flutter_poc`:

```bash
# iOS
fvm flutter build ios --simulator --debug
du -sk build/ios/iphonesimulator/Runner.app
xcrun lipo -detailed_info build/ios/iphonesimulator/Runner.app/Runner.debug.dylib

# Android
fvm flutter build apk --debug --target-platform android-arm64
stat -f "%z" build/app/outputs/flutter-apk/app-debug.apk
unzip -Z1 build/app/outputs/flutter-apk/app-debug.apk \
  | awk -F/ '/^lib\// {print $2}' | sort -u
```

Các số đo .app là disk usage của Simulator build, còn APK là kích thước file APK. Không so trực tiếp để kết luận download/installed size trên thiết bị thật. Chưa đo IPA, Android Release AAB/split APK, App Store thinning, hay overhead CPU/memory.

### 8.4. Quan sát Disk Buffering trên Android

Trong logcat sau khi nhấn Generate test error:

```text
D/disk_buffering_callback: 'logs' signals successfully stored in disk
D/ELASTIC_AGENT: About to start exporting from disk
```

Điều này cho thấy SDK đã ghi log xuống disk và bắt đầu export từ disk. Người thực hiện sau đó xác nhận thấy log trên Kibana.

**Chưa kiểm chứng:** lưu file cụ thể ở đâu, dữ liệu cache có được mã hóa không, giới hạn cache, retry, queue overflow, log mất/trùng khi mất mạng/restart/crash, và bảo mật khi thiết bị bị compromise.

## 9. Kết luận và công việc tiếp theo

Hướng sử dụng EDOT native thông qua Custom Bridge cho Flutter đã chứng minh được tính khả thi ở mức manual error logging và luồng ingest vào Elastic Cloud. Kết quả không đồng nghĩa rằng Flutter được Elastic hỗ trợ đầy đủ qua custom bridge hoặc giải pháp đã sẵn sàng cho production.

- [ ] Tạo và kiểm chứng Native Android standalone.
- [ ] Tạo và kiểm chứng React Native iOS/Android; đối chiếu SDK/bridge phù hợp với tài liệu Elastic hiện hành.
- [ ] Thiết kế Custom SDK thống nhất API, schema và allowlist attributes.
- [ ] Kiểm chứng disk cache/encryption, batching, ưu tiên severity, retry, offline, logout, crash và duplication.
- [ ] Đo release size, installed/download size, CPU và memory.
- [ ] Thiết kế bảo mật ingestion: app verification, auth/token, TLS/pinning, WAF, rate limit, phân tách hạ tầng; review với Infra/Security.

Kết quả được ghi nhận từ output terminal và xác nhận Kibana trong quá trình PoC, không phải báo cáo automated regression test hay đánh giá bảo mật production.

## 10. Tài liệu chính thức

- [Elastic – Managed OTLP quickstart](https://www.elastic.co/docs/solutions/observability/get-started/quickstart-elastic-cloud-otel-endpoint)
- [Elastic – EDOT Android getting started](https://www.elastic.co/docs/reference/opentelemetry/edot-sdks/android/getting-started)
- [Elastic – EDOT Android configuration](https://www.elastic.co/docs/reference/opentelemetry/edot-sdks/android/configuration)
- [Elastic – EDOT Android manual instrumentation](https://www.elastic.co/docs/reference/opentelemetry/edot-sdks/android/manual-instrumentation)
- [Elastic – EDOT Android release notes](https://www.elastic.co/docs/release-notes/edot/sdks/android)
- [Elastic – EDOT iOS official source](https://github.com/elastic/apm-agent-ios)
- [Flutter – Platform channels](https://docs.flutter.dev/platform-integration/platform-channels)
- [Android – Emulator network address space](https://developer.android.com/studio/run/emulator-networking-address)
- [Android – Network security configuration](https://developer.android.com/privacy-and-security/security-config)
- [React Native – Get started without a framework](https://reactnative.dev/docs/getting-started-without-a-framework)
