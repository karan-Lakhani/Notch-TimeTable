import Foundation
import Testing

@testable import IslandPlanner

private let anchor = Date(timeIntervalSince1970: 1_000_000)

private func makeDraft(target: String = "15", progress: String = "9") -> GoalDraft {
    var draft = GoalDraft(period: .week, anchor: anchor)
    draft.title = "Send cold emails"
    draft.targetText = target
    draft.progressText = progress
    return draft
}

@MainActor
@Suite("Goal draft")
struct GoalDraftTests {
    @Test func aNewDraftNeedsOnlyATitle() {
        var draft = GoalDraft(period: .month, anchor: anchor)
        #expect(draft.period == .month)
        #expect(draft.target == 1)
        #expect(draft.progress == 0)
        #expect(!draft.isValid)

        draft.title = "Ship"
        #expect(draft.isValid)
        draft.title = "  "
        #expect(!draft.isValid)
    }

    @Test(arguments: [("1", 1), ("15", 15), (" 15 ", 15)])
    func acceptsAWholeTargetOfAtLeastOne(text: String, expected: Int) {
        #expect(makeDraft(target: text, progress: "0").target == expected)
    }

    @Test(arguments: ["", " ", "0", "-3", "1.5", "ten", "1e3", "99999999999999999999"])
    func rejectsABadTarget(text: String) {
        let draft = makeDraft(target: text, progress: "0")
        #expect(draft.target == nil)
        #expect(draft.progress == nil)
        #expect(!draft.isValid)
    }

    @Test(arguments: [("0", 0), ("15", 15), (" 9 ", 9)])
    func acceptsProgressUpToTheTarget(text: String, expected: Int) {
        let draft = makeDraft(progress: text)
        #expect(draft.progress == expected)
        #expect(draft.isValid)
    }

    @Test(arguments: ["", "-1", "16", "2.5", "nine"])
    func rejectsProgressOutsideTheTarget(text: String) {
        let draft = makeDraft(progress: text)
        #expect(draft.progress == nil)
        #expect(!draft.isValid)
    }

    @Test func editingAnExistingGoalCopiesItsValues() {
        let goal = Goal(title: "Emails", period: .month, periodStart: anchor, target: 15, progress: 9)
        let draft = GoalDraft(goal, anchor: anchor)
        #expect(draft.title == "Emails")
        #expect(draft.period == .month)
        #expect(draft.target == 15)
        #expect(draft.progress == 9)
        #expect(draft.categoryID == nil)
        #expect(draft.isValid)
    }
}
