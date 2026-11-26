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
    var linkedTaskIDs: Set<UUID> = []
    /// What the sheet opened with, so that only the user's own changes are written.
    private(set) var originalProgressText = "0"
    private(set) var originalTaskIDs: Set<UUID> = []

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
        originalProgressText = progressText
        categoryID = goal.category?.id
        linkedTaskIDs = Set(goal.linkedTasks.map(\.id))
        originalTaskIDs = linkedTaskIDs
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

    var isProgressEdited: Bool {
        progressText != originalProgressText
    }

    /// A number the user did not type is not checked: lowering the target must not require
    /// retyping it.
    var isValid: Bool {
        !trimmedTitle.isEmpty && target != nil && (!isProgressEdited || progress != nil)
    }

    var addedTaskIDs: Set<UUID> {
        linkedTaskIDs.subtracting(originalTaskIDs)
    }

    var removedTaskIDs: Set<UUID> {
        originalTaskIDs.subtracting(linkedTaskIDs)
    }

    /// Lets a checkbox bind to one task's link.
    subscript(isLinked taskID: UUID) -> Bool {
        get { linkedTaskIDs.contains(taskID) }
        set {
            if newValue {
                linkedTaskIDs.insert(taskID)
            } else {
                linkedTaskIDs.remove(taskID)
            }
        }
    }

    /// Writes the title, numbers and links; the caller resolves `categoryID` and passes the
    /// tasks for `addedTaskIDs`. A typed progress is set after the links change, so it saves
    /// as typed; an untouched number still gains the completions of newly linked tasks.
    func apply(to goal: Goal, adding tasks: [TaskItem]) {
        goal.title = trimmedTitle
        if let target {
            goal.setTarget(target)
        }
        let removed = removedTaskIDs
        if !removed.isEmpty {
            goal.linkedTasks.removeAll { removed.contains($0.id) }
        }
        let linked = Set(goal.linkedTasks.map(\.id))
        let added = tasks.filter { !linked.contains($0.id) }
        if !added.isEmpty {
            goal.linkedTasks.append(contentsOf: added)
        }
        if isProgressEdited, let progress {
            goal.setProgress(progress)
        }
    }
}
