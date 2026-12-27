import CoreTransferable
import Foundation
import UniformTypeIdentifiers

nonisolated struct ShareablePhoto: Transferable, Sendable {
    let filename: String
    let render: @Sendable () async throws -> Data

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .jpeg) { photo in
            try await photo.render()
        }
        .suggestedFileName { $0.filename }
    }
}
