import Foundation

/// Scoped to a single Photos export and server. Only confirmed Immich IDs enter a pair.
final class EditPairs: @unchecked Sendable {
    private let lock = NSLock()
    private var ids: [String: String] = [:]

    private var owners: [String: String] = [:]
    private var ambiguous: Set<String> = []

    func record(_ variant: String, _ id: String) {
        lock.lock()
        defer { lock.unlock() }
        if variant.hasSuffix(":pairedVideo") {
            ids[variant] = id
            return
        }
        guard !variant.contains(":") || variant.hasSuffix(":edited") else { return }
        let source = String(variant.prefix { $0 != ":" })
        if let previous = owners[id], previous != source {
            ambiguous.insert(id)
        } else {
            owners[id] = source
        }
        ids[variant] = id
    }

    func pair(for source: String, live: Bool = false) -> (original: String, edit: String, motion: String?)? {
        lock.lock()
        defer { lock.unlock() }
        guard let original = ids[source], let edit = ids[source + ":edited"], original != edit,
              !ambiguous.contains(original), !ambiguous.contains(edit) else { return nil }
        let motion = ids[source + ":pairedVideo"]
        guard !live || motion != nil else { return nil }
        return (original, edit, motion)
    }
}

struct EditStack: Codable, Equatable {
    let id: String
    let primary: String
    let members: Set<String>

    enum Decision: Equatable {
        case create([String]), unchanged, conflict
    }

    static func plan(original: String, edit: String, existing: EditStack?,
                     editStackID: String?, managed: EditStack?, supportsMerge: Bool) -> Decision {
        guard original != edit else { return .conflict }
        guard let existing else {
            return managed == nil && editStackID == nil ? .create([edit, original]) : .conflict
        }
        guard existing.members.contains(original), existing.members.contains(existing.primary) else { return .conflict }
        if existing.id == editStackID, existing.primary == edit,
           existing.members == [original, edit] || existing == managed { return .unchanged }
        guard supportsMerge, editStackID == nil, existing == managed,
              !existing.members.contains(edit) else { return .conflict }
        // Immich 4 merges the stack referenced by its current primary into the new one.
        return .create([edit, existing.primary])
    }
}

/// Re-run the checksum check for unfinished pairs on resume, without persisting server IDs.
struct PendingEdits {
    private var sources: Set<String> = []
    mutating func begin(_ source: String) { sources.insert(source) }
    mutating func finish(_ source: String) { sources.remove(source) }
    func checkpoint(_ processed: Set<String>) -> Set<String> { processed.subtracting(sources) }
}
