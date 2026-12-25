import Testing
@testable import ImmiBridge

@Test func stackMembership() {
    let ids = EditPairs()
    ids.record("a:pairedVideo", "movie")
    ids.record("a:edited", "edit")
    #expect(ids.pair(for: "a") == nil)
    ids.record("a", "original")
    #expect(ids.pair(for: "a")?.original == "original")
    #expect(ids.pair(for: "a")?.edit == "edit")
    let prior = EditStack(id: "s", primary: "e", members: ["o", "e"])
    func plan(_ edit: String, _ stack: EditStack?, _ editedID: String?, _ known: EditStack?, _ merge: Bool = true) -> EditStack.Decision {
        EditStack.plan(original: "o", edit: edit, existing: stack, editStackID: editedID, managed: known, supportsMerge: merge)
    }
    #expect(plan("e", nil, nil, nil) == .create(["e", "o"]))
    #expect(plan("o", nil, nil, nil) == .conflict)
    #expect(plan("e", prior, "s", nil) == .unchanged)
    #expect(plan("x", prior, nil, nil) == .conflict)
    #expect(plan("x", prior, nil, prior, false) == .conflict)
    #expect(plan("x", prior, nil, prior) == .create(["x", "e"]))
    #expect(plan("x", prior, "other", prior) == .conflict)
}
