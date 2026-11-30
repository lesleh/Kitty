/// Being dragged. Nothing else starts until the drop; the brain makes the drop the pet's new home.
final class Held: Action {
    var priority: Int { 100 }
    var interrupts: Bool { true }
    var showsSittingDetails: Bool { true }

    func wants(_ moment: Moment) -> Bool { moment.happened(.pickedUp) }

    func update(_ moment: Moment) -> ActionStep? {
        if moment.droppedAt != nil { return nil }
        return ActionStep(pose: Pose(animation: .sit, eyes: .open(Gaze())))
    }
}
