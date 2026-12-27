# Mobile Logging PoC — four independent baseline apps

Mục tiêu: tạo 4 ứng dụng mẫu sạch để đo baseline và chuẩn bị nghiên cứu EDOT. Không có EDOT, không có OpenTelemetry SDK, không gửi log qua mạng, không chứa API Key và không kết nối với Elastic Cloud trong giai đoạn này. Không thay đổi EDOT Gateway đã dựng.

Bộ này gồm source màn hình cho cả 4 nền tảng, script gọi official generators trên macOS và hướng dẫn tạo project native bằng IDE. **Chưa phải 4 source repository đã scaffold sẵn**: Xcode, Android SDK/CLI, Flutter SDK và dependencies React Native không có trong workspace tạo bộ này. Không giả lập project/Gradle wrapper/Xcode settings bằng tay. Build và chạy trên máy Mac của bạn sau khi khởi tạo template chính thức.

## 1. Cấu trúc đích

Giải nén bộ này vào thư mục bất kỳ, ví dụ `~/mobile-logging-poc/mobile-app`. Giữ `edot-gateway` độc lập.

```text
mobile-logging-starter-kit/
├── README.md
├── setup.sh
├── sources/
│   ├── ios/ContentView.swift
│   ├── android/MainActivity.kt
│   ├── react-native/App.tsx
│   └── flutter/main.dart
├── tests/test_setup.sh
└── apps/                       # được tạo trên Mac khi chạy script
    ├── NativeIOS/               # official Xcode project
    ├── NativeAndroid/           # official Android project
    ├── ReactNativePoc/          # official React Native CLI template
    └── flutter_poc/             # official Flutter CLI template
```

Tất cả app sử dụng cùng hành vi:

- Một màn hình hiển thị tên nền tảng, bộ đếm lỗi, message cuối.
- **Generate test error**: tạo và bắt lỗi giả lập; ghi local console và tăng bộ đếm.
- **Reset**: reset trạng thái UI, không xóa console log cũ.
- Không crash, không thực hiện request HTTP, không đọc dữ liệu khách hàng.
- Tất cả dùng message `Mobile Logging PoC - Test Error`.
- Chỉ dùng API UI chuẩn của nền tảng. React Native dùng safe-area-context có sẵn trong template hiện đại.

## 2. Kiểm tra công cụ trước khi tạo

Từ thư mục kit:

```bash
bash setup.sh check
```

Đây chỉ là kiểm tra PATH. Kiểm tra thêm khi cần:

```bash
xcodebuild -version
xcrun simctl list devices booted
java -version
node --version
npm --version
flutter doctor -v
```

Cần Xcode đã setup, iOS Simulator; Android Studio, Android SDK và AVD; Node.js, CocoaPods/Ruby theo hướng dẫn React Native; Flutter SDK. Không cài hoặc nâng cấp global tool tự động. Nếu máy dùng FVM thì dùng bản Flutter đã được chọn trong workflow của bạn, hoặc chạy lệnh official CLI thủ công tương ứng.

Script mặc định tạo dưới `apps/` bên cạnh nó. Nếu muốn dùng thư mục khác, đặt biến `POC_APPS_DIR` là đường dẫn tuyệt đối và giữ cùng giá trị khi chạy các lệnh:

```bash
export POC_APPS_DIR="$HOME/mobile-logging-poc/mobile-app/apps"
```

Không chạy trong folder app ngân hàng hiện hữu. Script `create` từ chối thư mục project đã tồn tại. `apply` chỉ thay file màn hình và tự backup vào `apps/.poc-backups/`.

## 3. Native iOS — SwiftUI (tạo đầu tiên)

Apple hướng dẫn khởi tạo project bằng Xcode App template. Chúng ta dùng template thay vì tự viết project.pbxproj.

1. Tạo thư mục đích `mkdir -p apps` ở thư mục kit (nếu đổi POC_APPS_DIR, tạo thư mục đó).
2. Mở Xcode → File → New → Project → iOS → App.
3. Chọn:
   - Product Name: **NativeIOS**
   - Organization Identifier: `com.example.mobilelogging`
   - Interface: SwiftUI
   - Language: Swift
   - Storage: None (nếu Xcode có lựa chọn này).
   - Team: None nếu chỉ sử dụng Simulator; cấu hình signing nếu dùng thiết bị thật.
4. Lưu project vào thư mục **apps** (không tạo một lớp thư mục NativeIOS ngoài project; Xcode sẽ tạo).
5. Trong target settings, chọn iOS Deployment Target **16.0 hoặc cao hơn**. Đây là lựa chọn bảo thủ để tương thích với các release EDOT iOS mới hơn; đối chiếu yêu cầu chính xác khi chọn SDK version.
6. Quay lại Terminal ở thư mục kit:

```bash
bash setup.sh apply ios
open apps/NativeIOS/NativeIOS.xcodeproj
```

Nếu dùng POC_APPS_DIR khác, mở project dưới đường dẫn tương ứng. Nếu structure khác, thay thủ công file ContentView.swift của template bằng `sources/ios/ContentView.swift`. Giữ file @main App do Xcode sinh ra.

Chọn iPhone Simulator → Cmd+R. Nhấn Generate test error, kiểm tra log trong Debug Console (View → Debug Area → Activate Console).

Official:
- https://developer.apple.com/documentation/xcode/creating-an-xcode-project-for-an-app
- https://developer.apple.com/documentation/swiftui

## 4. Native Android — Kotlin / Jetpack Compose

Phương án 1: dùng Android Studio theo hướng dẫn chính thức, không cần Android CLI mới.

1. New Project → Empty Activity (Compose, không chọn Empty Views Activity).
2. Name: **NativeAndroid**
3. Package name: `com.example.mobilelogging.android`
4. Save location: `<app-root>/NativeAndroid`
5. Language: Kotlin.
6. Minimum SDK: API 26 (Android 8.0), để tránh phải cấu hình desugaring do minSdk thấp khi bổ sung EDOT.
7. Finish, chờ Gradle Sync, sau đó từ kit:

```bash
bash setup.sh apply android
```

Phương án 2: nếu đã cài **Android CLI chính thức hiện đại** hỗ trợ `android create` (khác với lệnh android tool cũ):

```bash
android create --list
bash setup.sh create android
```

Script gọi `android create` với app ID, namespace và min SDK như trên, dùng default empty Compose template. Nếu CLI không có hoặc template khác, quay về phương án Android Studio. Không cần cài CLI chỉ để làm PoC.

Mở project trong Android Studio → chọn emulator → Run. Hoặc build debug sau khi SDK đã setup:

```bash
cd apps/NativeAndroid
./gradlew :app:assembleDebug
```

Logcat filter theo tag `MobileLoggingPoC`, hoặc:

```bash
adb logcat -s MobileLoggingPoC:E
```

Official:
- https://developer.android.com/develop/ui/compose/setup
- https://developer.android.com/tools/agents/android-cli/commands/create
- https://developer.android.com/studio/projects/create-project.html

## 5. React Native — TypeScript / bare native project

Chọn React Native không dùng framework (Community CLI) để có sẵn hai thư mục ios/ và android/ cho native bridge về sau. Không chọn Expo ở PoC này. React Native chính thức khuyến nghị framework cho nhiều app mới, nhưng cũng tài liệu hóa đầy đủ cách khởi tạo không framework khi có yêu cầu native riêng.

Từ thư mục kit:

```bash
bash setup.sh create react-native
```

Script dùng lệnh chính thức `npx @react-native-community/cli@latest init ReactNativePoc`. Khi CLI sinh project xong, nó thay App.tsx bằng màn hình PoC; giữ nguyên native projects và cấu hình build do CLI sinh ra. Nếu CLI hỏi cài pods/dependencies, làm theo hướng dẫn của CLI. Không dùng global react-native-cli cũ.

Chạy:

```bash
cd apps/ReactNativePoc
npm start
```

Mở terminal khác ở project:

```bash
npm run ios
# hoặc trên Android emulator:
npm run android
```

Nếu lỗi iOS dependencies, theo tài liệu React Native:

```bash
cd ios
bundle install
bundle exec pod install
cd ..
```

Lỗi giả lập chỉ hiện trong JS console (React Native DevTools); chưa gọi native SDK. Khi build baseline, ghi lại version React Native từ package.json và giữ lockfile của package manager mà generator chọn. Nếu generator đã tạo app nhưng source chưa được chép, sau khi hoàn thành setup chạy `bash setup.sh apply react-native` từ kit.

Official:
- https://reactnative.dev/docs/getting-started-without-a-framework
- https://reactnative.dev/docs/set-up-your-environment
- https://reactnative.dev/docs/safeareaview (khuyến nghị react-native-safe-area-context)

## 6. Flutter — Dart / Android và iOS

Từ thư mục kit:

```bash
bash setup.sh create flutter
```

Script dùng official `flutter create --empty --platforms=android,ios --org com.example.mobilelogging flutter_poc` và thay file lib/main.dart. Không tạo thêm web/desktop; không thêm Flutter plugin ngoài template.

Chạy:

```bash
cd apps/flutter_poc
flutter analyze
flutter devices
flutter run
```

Nhấn Generate test error và xem Debug Console hoặc output của flutter run. Nếu cần phân tích source sau khi tạo thủ công, chạy `bash setup.sh apply flutter` từ kit.

Official:
- https://docs.flutter.dev/reference/create-new-app
- https://docs.flutter.dev/reference/flutter-cli

## 7. Acceptance checklist cho từng app

- Project đã được tạo bằng template chính thức; dependencies resolve thành công.
- App build và mở được trên emulator/simulator.
- Bộ đếm ban đầu bằng 0; nhấn Generate test error hai lần → 2.
- Last event hiển thị `Mobile Logging PoC - Test Error`.
- Console có synthetic error tương ứng; app không crash.
- Nhấn Reset → bộ đếm bằng 0 và last event về trạng thái ban đầu.
- Không có log mới trên Kibana từ app này vì chưa tích hợp EDOT.
- Lưu version Xcode/Swift; Android SDK/AGP/Kotlin/Gradle; RN/Node; Flutter/Dart; build type và kích thước binary baseline để so sánh sau khi tích hợp SDK.

## 8. Kế hoạch giai đoạn tiếp theo

1. EDOT Android / iOS: xác minh version, API logging thủ công và khả năng tắt instrumentation không thuộc phạm vi. Dùng cùng message synthetic.
2. Endpoint dev: iOS Simulator sẽ dự kiến truy cập localhost Mac; Android Emulator dùng host alias 10.0.2.2. Cần kiểm chứng access tới cổng loopback Docker đang publish, Android cleartext policy và iOS ATS trước khi chạy. Không mở gateway ra LAN/Internet ở giai đoạn này; không thêm API Key Elastic vào app.
3. Chỉ sau khi native logs được xác nhận trong Kibana mới thiết kế native library và dùng RN native module / Flutter plugin (platform channel).
4. Lấy release notes và yêu cầu SDK chính xác tại thời điểm chọn version; chưa thêm bất kỳ dependency EDOT nào trong starter.

EDOT:
- https://www.elastic.co/docs/reference/opentelemetry/edot-sdks/android/getting-started
- https://www.elastic.co/docs/reference/opentelemetry/edot-sdks/ios/getting-started
- https://www.elastic.co/docs/release-notes/edot/sdks/ios

## 9. Tình trạng kiểm chứng của starter

Script được kiểm tra cú pháp Bash và smoke test thao tác áp dụng source/backup với các fixture. Không tuyên bố đã compile hoặc chạy 4 mobile app: các toolchain không có trong môi trường tạo kit. Việc tạo project chính thức và build thực tế sẽ diễn ra trên Mac.
