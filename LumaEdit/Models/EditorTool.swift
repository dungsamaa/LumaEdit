import Foundation

nonisolated enum EditorTool: String, CaseIterable, Identifiable, Sendable {
    case filters
    case adjust

    var id: Self { self }

    var title: String {
        switch self {
        case .filters: "Bộ lọc"
        case .adjust: "Chỉnh tay"
        }
    }

    var systemImage: String {
        switch self {
        case .filters: "camera.filters"
        case .adjust: "slider.horizontal.3"
        }
    }
}
