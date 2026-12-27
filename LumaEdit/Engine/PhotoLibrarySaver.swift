import Foundation
import Photos

enum PhotoLibrarySaver {
    enum SaveError: LocalizedError, Sendable {
        case permissionDenied

        var errorDescription: String? {
            switch self {
            case .permissionDenied:
                "Chưa có quyền lưu ảnh. Hãy bật quyền Thêm ảnh trong Cài đặt."
            }
        }
    }

    static func saveJPEG(_ data: Data) async throws {
        let status = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
        guard status == .authorized || status == .limited else {
            throw SaveError.permissionDenied
        }

        try await PHPhotoLibrary.shared().performChanges {
            let request = PHAssetCreationRequest.forAsset()
            request.addResource(with: .photo, data: data, options: nil)
        }
    }
}
