import SwiftUI

struct GifDetailView: View {
    @Environment(\.dismiss) private var dismiss
    @State var item: GifItem
    let viewModel: GifLibraryViewModel

    @State private var previewSize: PreviewWidgetSize = .small
    @State private var displayMode: WidgetDisplayMode = .fill
    @State private var simulateWidgetSpeed = false
    @State private var showDeleteConfirm = false

    enum PreviewWidgetSize: String, CaseIterable, Identifiable {
        case small = "Nhỏ"
        case medium = "Vừa"
        case large = "Lớn"

        var id: String { rawValue }

        var dimensions: CGSize {
            switch self {
            case .small: return CGSize(width: 164, height: 164)
            case .medium: return CGSize(width: 328, height: 164)
            case .large: return CGSize(width: 328, height: 328)
            }
        }
    }

    var body: some View {
        Form {
            Section("Xem trước Widget") {
                VStack(spacing: 14) {
                    Picker("Kích cỡ", selection: $previewSize) {
                        ForEach(PreviewWidgetSize.allCases) { size in
                            Text(size.rawValue).tag(size)
                        }
                    }
                    .pickerStyle(.segmented)

                    ZStack(alignment: .bottomLeading) {
                        AnimatedGifView(
                            item: item,
                            displayMode: displayMode,
                            playbackInterval: simulateWidgetSpeed ? 1.0 : nil
                        )
                        .frame(width: previewSize.dimensions.width, height: previewSize.dimensions.height)
                        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                        .shadow(color: .black.opacity(0.18), radius: 10, y: 5)

                        if !item.caption.isEmpty {
                            Text(item.caption)
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 4)
                                .background(.black.opacity(0.5), in: Capsule())
                                .padding(12)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)

                    Picker("Khung hình", selection: $displayMode) {
                        Text("Lấp đầy (Fill)").tag(WidgetDisplayMode.fill)
                        Text("Vừa khung (Fit)").tag(WidgetDisplayMode.fit)
                    }
                    .pickerStyle(.segmented)

                    Toggle("Mô phỏng tốc độ Widget (1s/khung)", isOn: $simulateWidgetSpeed)
                }
                .padding(.vertical, 4)
            }

            Section("Thông tin GIF") {
                TextField("Tên GIF", text: $item.name)
                TextField("Chú thích hiển thị trên Widget (tùy chọn)", text: $item.caption)

                LabeledContent("Số khung hình", value: "\(item.frameCount) khung")
                LabeledContent("Thời lượng gốc", value: String(format: "%.2f giây", item.totalDuration))
            }

            Section {
                Button("Lưu thay đổi & Đồng bộ Widget") {
                    viewModel.update(item)
                }
                .fontWeight(.semibold)

                Button("Xóa GIF này", role: .destructive) {
                    showDeleteConfirm = true
                }
            }
        }
        .navigationTitle(item.name)
        .navigationBarTitleDisplayMode(.inline)
        .confirmationDialog("Xóa ảnh GIF này?", isPresented: $showDeleteConfirm, titleVisibility: .visible) {
            Button("Xóa", role: .destructive) {
                viewModel.delete(item)
                dismiss()
            }
            Button("Hủy", role: .cancel) {}
        }
    }
}
