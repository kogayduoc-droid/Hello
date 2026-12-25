import PhotosUI
import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    @State private var viewModel = GifLibraryViewModel()
    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var isFileImporterPresented = false
    @State private var isGuidePresented = false

    private let columns = [
        GridItem(.flexible(), spacing: 14),
        GridItem(.flexible(), spacing: 14)
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    importBanner

                    if let status = viewModel.statusMessage {
                        Label(status, systemImage: "checkmark.circle.fill")
                            .font(.footnote)
                            .foregroundStyle(.green)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(.green.opacity(0.12), in: RoundedRectangle(cornerRadius: 10))
                    }

                    if viewModel.gifs.isEmpty {
                        ContentUnavailableView(
                            "Chưa có ảnh GIF nào",
                            systemImage: "photo.stack",
                            description: Text("Chọn một ảnh GIF từ thư viện Ảnh hoặc Tệp để đưa lên màn hình chính.")
                        )
                        .padding(.top, 40)
                    } else {
                        Text("Thư viện GIF (\(viewModel.gifs.count))")
                            .font(.headline)

                        LazyVGrid(columns: columns, spacing: 14) {
                            ForEach(viewModel.gifs) { gif in
                                NavigationLink(value: gif) {
                                    GifCardView(item: gif)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
                .padding()
            }
            .navigationTitle("GIF Widget")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        isGuidePresented = true
                    } label: {
                        Image(systemName: "questionmark.circle")
                    }
                    .accessibilityLabel("Hướng dẫn thêm widget")
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        viewModel.reloadWidgets()
                    } label: {
                        Image(systemName: "arrow.clockwise")
                    }
                    .accessibilityLabel("Đồng bộ Widget")
                }
            }
            .navigationDestination(for: GifItem.self) { gif in
                GifDetailView(item: gif, viewModel: viewModel)
            }
            .onChange(of: selectedPhotoItem) { _, newValue in
                guard let newValue else { return }
                Task {
                    await viewModel.importFromPhotosItem(newValue)
                    selectedPhotoItem = nil
                }
            }
            .fileImporter(
                isPresented: $isFileImporterPresented,
                allowedContentTypes: [.gif],
                allowsMultipleSelection: false
            ) { result in
                switch result {
                case .success(let urls):
                    if let url = urls.first {
                        Task { await viewModel.importFromFileURL(url) }
                    }
                case .failure(let error):
                    viewModel.errorMessage = error.localizedDescription
                }
            }
            .alert(
                "Lỗi nhập GIF",
                isPresented: Binding(
                    get: { viewModel.errorMessage != nil },
                    set: { if !$0 { viewModel.errorMessage = nil } }
                )
            ) {
                Button("Đóng", role: .cancel) {}
            } message: {
                Text(viewModel.errorMessage ?? "")
            }
            .sheet(isPresented: $isGuidePresented) {
                WidgetGuideSheet()
            }
            .overlay {
                if viewModel.isImporting {
                    ZStack {
                        Color.black.opacity(0.25).ignoresSafeArea()
                        VStack(spacing: 12) {
                            ProgressView()
                                .controlSize(.large)
                            Text("Đang tối ưu khung hình cho Widget...")
                                .font(.subheadline.weight(.medium))
                        }
                        .padding(24)
                        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
                    }
                }
            }
        }
    }

    private var importBanner: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Thêm ảnh GIF vào Widget")
                .font(.headline)

            Text("Ảnh GIF sẽ được tự động tối ưu kích thước để chạy ổn định trong giới hạn bộ nhớ 30 MB của iOS WidgetKit.")
                .font(.caption)
                .foregroundStyle(.secondary)

            HStack(spacing: 10) {
                PhotosPicker(
                    selection: $selectedPhotoItem,
                    matching: .images,
                    photoLibrary: .shared()
                ) {
                    Label("Chọn từ Ảnh", systemImage: "photo.on.rectangle.angled")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                }
                .buttonStyle(.borderedProminent)

                Button {
                    isFileImporterPresented = true
                } label: {
                    Label("File .GIF", systemImage: "folder")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                }
                .buttonStyle(.bordered)
            }
        }
        .padding(16)
        .background(.secondary.opacity(0.08), in: RoundedRectangle(cornerRadius: 16))
    }
}

private struct GifCardView: View {
    let item: GifItem

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ZStack(alignment: .topTrailing) {
                AnimatedGifView(item: item, displayMode: .fill)
                    .frame(height: 150)
                    .frame(maxWidth: .infinity)
                    .clipShape(RoundedRectangle(cornerRadius: 16))

                Text("\(item.frameCount)f")
                    .font(.caption2.weight(.bold))
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(.ultraThinMaterial, in: Capsule())
                    .padding(8)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(item.name)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)

                if !item.caption.isEmpty {
                    Text(item.caption)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            .padding(.horizontal, 4)
        }
    }
}

private struct WidgetGuideSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section("Cách thêm GIF Widget lên màn hình chính") {
                    Label("1. Nhấn giữ vùng trống trên màn hình chính iPhone.", systemImage: "hand.tap")
                    Label("2. Chọn nút '+' (hoặc Sửa → Thêm tiện ích) ở góc trên.", systemImage: "plus.circle")
                    Label("3. Tìm 'GIF Widget' và chọn cỡ Nhỏ, Vừa hoặc Lớn.", systemImage: "square.grid.2x2")
                    Label("4. Nhấn giữ widget → 'Sửa tiện ích' để chọn ảnh GIF và tốc độ chuyển khung.", systemImage: "slider.horizontal.3")
                }

                Section("Lưu ý về iOS WidgetKit") {
                    Text("iOS giới hạn tần suất làm mới timeline của Widget để tiết kiệm pin. Ứng dụng lên lịch chuyển khung tự động (tối thiểu 1 giây/khung) kèm nút Play/Pause và Next Frame trực tiếp ngay trên Widget (iOS 17+).")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Hướng dẫn")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Xong") { dismiss() }
                }
            }
        }
    }
}
