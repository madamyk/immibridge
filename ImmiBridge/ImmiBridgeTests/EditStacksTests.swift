import Testing
@testable import ImmiBridge

@Test func stackMembership() {
    let ids = EditPairs()
    ids.record("a:edited", "edit")
    #expect(ids.pair(for: "a") == nil)
    ids.record("a", "original")
    #expect(ids.pair(for: "a")?.original == "original")
    #expect(ids.pair(for: "a")?.edit == "edit")
    #expect(ids.pair(for: "a", live: true) == nil)
    ids.record("a:pairedVideo", "movie")
    #expect(ids.pair(for: "a", live: true)?.motion == "movie")
    ids.record("b", "original")
    ids.record("b:edited", "another")
    #expect(ids.pair(for: "a") == nil)
    #expect(ids.pair(for: "b") == nil)
    let prior = EditStack(id: "s", primary: "e", members: ["o", "e"])
    func plan(_ edit: String, _ stack: EditStack?, _ editedID: String?, _ known: EditStack?, _ merge: Bool = true) -> EditStack.Decision {
        EditStack.plan(original: "o", edit: edit, existing: stack, editStackID: editedID, managed: known, supportsMerge: merge)
    }
    #expect(plan("e", nil, nil, nil) == .create(["e", "o"]))
    #expect(plan("e", nil, nil, prior) == .conflict)
    #expect(plan("o", nil, nil, nil) == .conflict)
    #expect(plan("e", prior, "s", nil) == .unchanged)
    #expect(plan("x", prior, nil, nil) == .conflict)
    #expect(plan("x", prior, nil, prior, false) == .conflict)
    #expect(plan("x", prior, nil, prior) == .create(["x", "e"]))
    #expect(plan("x", prior, "other", prior) == .conflict)
}

@Test func resumePendingStacks() {
    var pending = PendingEdits()
    pending.begin("one")
    pending.begin("two")
    #expect(pending.checkpoint(["one", "two", "plain"]) == ["plain"])
    pending.finish("one")
    #expect(pending.checkpoint(["one", "two", "plain"]) == ["one", "plain"])
}
