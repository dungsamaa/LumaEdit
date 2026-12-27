# LumaEdit

Ứng dụng chỉnh ảnh tối giản cho **iOS 27** viết thuần bằng **SwiftUI**, **Core Image** và **Liquid Glass** — cài sẵn 10 bộ màu hot trend TikTok, không thư viện ngoài, không giao diện rườm rà.

## Tính năng

- **10 bộ màu TikTok cài sẵn** (kèm thanh cường độ `0–100%` và thumbnail xem trước trực tiếp):
  - `Gốc` — Ảnh nguyên bản
  - `CCD 04` — Digicam retro, bóng xanh nhẹ, hạt phim mịn
  - `Portra` — Tông phim ấm tự nhiên, giữ màu da mềm
  - `Fuji NC` — Classic Chrome, xanh lá/lam dịu, tương phản nhẹ
  - `White Tea` — Sáng trong nhẹ nhàng, mềm vùng sáng
  - `Tokyo` — Moody điện ảnh, bóng lạnh sâu
  - `16mm` — Vlog du lịch ấm, fade matte & grain phim
  - `Clean` — Tự nhiên sắc nét, tối giản
  - `Sun Kiss` — Nắng chiều vàng ấm
  - `Mono` — Đen trắng tương phản cao kiểu Leica
- **Pipeline GPU Core Image** ([`PhotoRenderEngine.swift`](LumaEdit/Engine/PhotoRenderEngine.swift)): chạy nền trên `actor`, tự xoay đúng EXIF, preview 1600px mượt khi kéo thanh trượt và xuất ảnh **độ phân giải gốc Display P3**.
- **9 thanh chỉnh tay** chồng lên bộ lọc: Sáng, Tương phản, Ấm áp, Bão hòa, Vùng sáng, Vùng tối, Phai màu, Hạt phim, Viền tối.
- **Trải nghiệm darkroom gọn gàng**: nhấn giữ lên ảnh để so sánh với ảnh gốc, chạm 2 lần / chụm để phóng to, Hoàn tác / Làm lại, lưu thẳng vào Thư viện Ảnh hoặc chia sẻ bản gốc qua `ShareLink`.

## Yêu cầu

- **Xcode 27** trở lên
- **iOS 27.0+** (iPhone / iPad)
- **Swift 6** (strict concurrency)

## Cách mở và chạy

1. Clone repo và mở [`LumaEdit.xcodeproj`](LumaEdit.xcodeproj) bằng Xcode 27:
   ```bash
   git clone https://github.com/dungsamaa/LumaEdit.git
   open LumaEdit/LumaEdit.xcodeproj
   ```
2. Chọn iPhone Simulator (iOS 27) hoặc thiết bị thật rồi bấm `Cmd + R`.
3. Chạy bộ test Swift Testing bằng `Cmd + U` ([`FilterPipelineTests.swift`](LumaEditTests/FilterPipelineTests.swift)).
   *(Có thể nhấn **Ảnh mẫu** ngay trên màn hình trống để thử toàn bộ bộ lọc trên Simulator.)*

*(Nếu muốn tạo lại project bằng XcodeGen: chạy `xcodegen generate` từ [`project.yml`](project.yml).)*

## Cấu trúc mã nguồn

```text
LumaEdit/
├── App/       # LumaEditApp
├── Models/    # EditAdjustments, FilterPreset, EditorTool, AdjustmentControl, EditHistory, EditSnapshot
├── Engine/    # PhotoRenderEngine (Core Image actor), PhotoLibrarySaver, ShareablePhoto
├── State/     # PhotoEditorModel (@MainActor @Observable)
├── Views/     # EditorScreen, PhotoCanvasView, FilterStripView, FilterThumbnailButton, AdjustmentPanelView
└── Resources/ # Assets.xcassets
LumaEditTests/ # FilterPipelineTests (Swift Testing)
```
