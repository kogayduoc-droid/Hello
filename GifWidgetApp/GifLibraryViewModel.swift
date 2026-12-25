import Foundation
import Observation
import PhotosUI
import SwiftUI
import UniformTypeIdentifiers
import WidgetKit

/// Transferable wrapper that preserves raw animated GIF bytes from PhotosPicker.
struct GifDataTransferable: Transferable {
    let data: Data

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(importedContentType: .gif) { data in
            GifDataTransferable(data: data)
        }
        DataRepresentation(importedContentType: .image) { data in
            GifDataTransferable(data: data)
        }
    }
}

@MainActor
@Observable
final class GifLibraryViewModel {
    var gifs: [GifItem] = []
    var isImporting = false
    var errorMessage: String?
    var statusMessage: String?

    init() {
        reload()
    }

    func reload() {
        gifs = GifStorage.shared.loadAllGifs()
    }

    func importFromPhotosItem(_ pickerItem: PhotosPickerItem) async {
        isImporting = true
        errorMessage = nil
        defer { isImporting = false }

        do {
            guard let transferred = try await pickerItem.loadTransferable(type: GifDataTransferable.self) else {
                errorMessage = "Không thể tải dữ liệu ảnh từ thư viện."
                return
            }
            let defaultName = "GIF \(gifs.count + 1)"
            let saved = try await Task.detached(priority: .userInitiated) {
                try GifStorage.shared.saveGif(from: transferred.data, name: defaultName)
            }.value

            reload()
            WidgetCenter.shared.reloadAllTimelines()
            statusMessage = "Đã thêm \"\(saved.name)\" (\(saved.frameCount) khung hình)."
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func importFromFileURL(_ url: URL) async {
        isImporting = true
        errorMessage = nil
        defer { isImporting = false }

        let didAccess = url.startAccessingSecurityScopedResource()
        defer {
            if didAccess { url.stopAccessingSecurityScopedResource() }
        }

        do {
            let data = try Data(contentsOf: url)
            let name = url.deletingPathExtension().lastPathComponent
            let saved = try await Task.detached(priority: .userInitiated) {
                try GifStorage.shared.saveGif(from: data, name: name)
            }.value

            reload()
            WidgetCenter.shared.reloadAllTimelines()
            statusMessage = "Đã nhập \"\(saved.name)\" (\(saved.frameCount) khung hình)."
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func update(_ item: GifItem) {
        do {
            try GifStorage.shared.updateGif(item)
            reload()
            WidgetCenter.shared.reloadAllTimelines()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func delete(_ item: GifItem) {
        do {
            try GifStorage.shared.deleteGif(id: item.id)
            reload()
            WidgetCenter.shared.reloadAllTimelines()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func reloadWidgets() {
        WidgetCenter.shared.reloadAllTimelines()
        statusMessage = "Đã đồng bộ lại tất cả GIF Widget."
    }
}
