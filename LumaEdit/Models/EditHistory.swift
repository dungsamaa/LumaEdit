import Foundation

nonisolated struct EditHistory: Equatable, Sendable {
    private var undoStack: [EditSnapshot] = []
    private var redoStack: [EditSnapshot] = []
    private let limit = 40

    var canUndo: Bool { !undoStack.isEmpty }
    var canRedo: Bool { !redoStack.isEmpty }

    mutating func record(_ snapshot: EditSnapshot) {
        if undoStack.last == snapshot { return }
        undoStack.append(snapshot)
        if undoStack.count > limit {
            undoStack.removeFirst(undoStack.count - limit)
        }
        redoStack.removeAll()
    }

    mutating func undo(current: EditSnapshot) -> EditSnapshot? {
        guard let previous = undoStack.popLast() else { return nil }
        redoStack.append(current)
        return previous
    }

    mutating func redo(current: EditSnapshot) -> EditSnapshot? {
        guard let next = redoStack.popLast() else { return nil }
        undoStack.append(current)
        return next
    }

    mutating func clear() {
        undoStack.removeAll()
        redoStack.removeAll()
    }
}
