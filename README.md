# GIF Widget iOS App (SwiftUI + WidgetKit)

Ứng dụng iOS cho phép nhập ảnh GIF từ **Thư viện Ảnh (Photos)** hoặc **Tệp (.gif)**, tự động tối ưu khung hình cho bộ nhớ WidgetKit và chạy trực tiếp trên màn hình chính iPhone ở các cỡ **Nhỏ (Small)**, **Vừa (Medium)** và **Lớn (Large)**.

## Tính năng chính

- **Nhập ảnh GIF dễ dàng**: Hỗ trợ chọn trực tiếp từ `PhotosPicker` (giữ nguyên dữ liệu GIF động) và `Files` (`.gif`).
- **Tích hợp sẵn 2 GIF mẫu**: Tự động tạo `Sóng Neon` và `Hành Tinh Nhịp Đập` ở lần mở đầu tiên để test widget ngay lập tức.
- **Tối ưu bộ nhớ WidgetKit (< 30 MB)**: `GifDecoder` dùng `ImageIO` (`CGImageSourceCreateThumbnailAtIndex`) để lấy mẫu tối đa 24 khung hình, thu nhỏ về tối đa 420px và lưu vào **App Group** dùng chung.
- **Cấu hình trực tiếp trên Widget (iOS 17+ `AppIntentConfiguration`)**:
  - Chọn ảnh GIF muốn hiển thị cho từng widget riêng biệt.
  - Chỉnh tốc độ chuyển khung (`1.0s – 10.0s / khung`).
  - Chọn chế độ khung hình (`Lấp đầy (Fill)` hoặc `Vừa khung (Fit)`).
  - Bật/tắt nút điều khiển tương tác.
- **Tương tác ngay trên màn hình chính (iOS 17+ Interactive Widget)**: Nút **Play / Pause** và **Next Frame** hoạt động trực tiếp mà không cần mở app.
- **Xem trước trong app**: Xem trước ảnh GIF ở 3 kích cỡ Small / Medium / Large, sửa tên, thêm chú thích (caption) và đồng bộ tức thì bằng `WidgetCenter.shared.reloadAllTimelines()`.

## Cấu trúc thư mục

```text
├── GifWidgetApp.xcodeproj/      # Mở trực tiếp bằng Xcode 15+
├── project.yml                  # File cấu hình XcodeGen (tùy chọn)
├── Shared/                      # Mã nguồn dùng chung cho cả App & Widget Extension
│   ├── AppGroup.swift           # Cấu hình App Group & thư mục lưu trữ chung
│   ├── GifModels.swift          # GifItem, WidgetDisplayMode
│   ├── GifDecoder.swift         # Giải mã & nén khung hình GIF bằng ImageIO
│   ├── GifStorage.swift         # Lưu/đọc khung hình & trạng thái Play/Pause
│   └── SampleGifGenerator.swift # Tự tạo ảnh GIF mẫu ở lần chạy đầu
├── GifWidgetApp/                # Target ứng dụng chính (iOS 17+)
│   ├── GifWidgetApp.swift
│   ├── GifLibraryViewModel.swift
│   ├── ContentView.swift
│   ├── GifDetailView.swift
│   ├── AnimatedGifView.swift
│   ├── Info.plist
│   ├── GifWidgetApp.entitlements
│   └── Assets.xcassets/
└── GifWidgetExtension/          # Target WidgetKit Extension (iOS 17+)
    ├── GifWidgetBundle.swift
    ├── GifWidget.swift
    ├── GifWidgetIntents.swift
    ├── Info.plist
    ├── GifWidgetExtension.entitlements
    └── Assets.xcassets/
```

## Hướng dẫn chạy trên macOS / Xcode

**Yêu cầu:** macOS với Xcode 15.0+ và iOS 17.0+ (Simulator hoặc iPhone thật).

1. Mở file `GifWidgetApp.xcodeproj` bằng Xcode (hoặc chạy `xcodegen generate` nếu bạn dùng XcodeGen).
2. Chọn target **GifWidgetApp** → tab **Signing & Capabilities**:
   - Chọn **Team** Apple Developer của bạn.
   - Đổi **Bundle Identifier** nếu cần (ví dụ: `com.<ten-cua-ban>.gifwidget`).
   - Đảm bảo **App Groups** đã bật `group.com.gifwidget.app` (hoặc đổi trùng khớp trong cả `Shared/AppGroup.swift`, `GifWidgetApp/GifWidgetApp.entitlements`, và `GifWidgetExtension/GifWidgetExtension.entitlements`).
3. Lặp lại bước chọn **Team** và **App Groups** cho target **GifWidgetExtension** (Bundle ID nên là `<app-bundle-id>.widget`).
4. Chọn scheme **GifWidgetApp** và nhấn **Run (⌘R)** trên iOS Simulator hoặc iPhone thật.

## Cách thêm Widget lên màn hình chính iPhone

1. Mở app **GIF Widget** một lần (2 GIF mẫu sẽ được tạo sẵn, hoặc chọn thêm GIF từ Photos/Files).
2. Quay ra màn hình chính, nhấn giữ vùng trống → nhấn **+** (hoặc **Sửa → Thêm tiện ích**).
3. Tìm **GIF Widget**, chọn cỡ Nhỏ / Vừa / Lớn và nhấn **Thêm tiện ích**.
4. Nhấn giữ widget → **Sửa tiện ích** để chọn GIF, chỉnh tốc độ chuyển khung hoặc chế độ Fill/Fit.

> **Lưu ý về giới hạn của Apple WidgetKit:** iOS không cho phép chạy video/GIF 30fps liên tục trên Home Screen để bảo vệ pin. App này sử dụng cơ chế chính thống của Apple (`AppIntentTimelineProvider` + `contentTransition(.opacity)`) để chuyển khung định kỳ (tối thiểu 1 giây/khung) kết hợp nút điều khiển tương tác iOS 17+, hoàn toàn an toàn khi đưa lên App Store.
