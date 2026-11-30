/// Sitting still: what the pet does when nothing else wants to happen.
final class Idle: Action {
    var priority: Int { 0 }
    var givesWay: Bool { true }
    var showsSittingDetails: Bool { true }

    func wants(_ moment: Moment) -> Bool { true }

    func update(_ moment: Moment) -> ActionStep? {
        ActionStep(pose: Pose(animation: .sit, eyes: .open(Gaze())))
    }
}
