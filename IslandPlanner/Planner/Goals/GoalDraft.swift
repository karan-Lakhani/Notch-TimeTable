import Foundation

/// The editable values of a goal. Numbers are text so Save always sees what is typed.
struct GoalDraft {
    var title = ""
    var period: GoalPeriod
    /// A date inside the week or month the goal was added or opened in.
    let anchor: Date
    var targetText = "1"
    var progressText = "0"
    var categoryID: UUID?

    init(period: GoalPeriod, anchor: Date) {
        self.period = period
        self.anchor = anchor
    }

    init(_ goal: Goal, anchor: Date) {
        title = goal.title
        period = goal.period
        self.anchor = anchor
        targetText = String(goal.target)
        progressText = String(goal.progress)
        categoryID = goal.category?.id
    }

    var trimmedTitle: String {
        title.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var target: Int? {
        guard let value = Int(targetText.trimmingCharacters(in: .whitespaces)), value >= 1 else {
            return nil
        }
        return value
    }

    var progress: Int? {
        guard let value = Int(progressText.trimmingCharacters(in: .whitespaces)),
              let target,
              (0...target).contains(value)
        else { return nil }
        return value
    }

    var isValid: Bool {
        !trimmedTitle.isEmpty && target != nil && progress != nil
    }
}
