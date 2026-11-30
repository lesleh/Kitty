import Foundation

/// An animation's timing: which art frame shows at each step, and for how long.
struct Clip: Equatable {
    /// Indexes into the animation's frames, one per step. A frame can repeat.
    let frames: [Int]
    let frameTimes: [TimeInterval]
    let loops: Bool

    init(frames: [Int], frameTimes: [TimeInterval], loops: Bool = false) {
        precondition(frames.count == frameTimes.count && !frames.isEmpty, "Each step needs one frame and one time")
        self.frames = frames
        self.frameTimes = frameTimes
        self.loops = loops
    }

    /// Frames 0, 1, 2 and so on, each shown for the same time.
    init(frameCount: Int, every time: TimeInterval, loops: Bool = false) {
        self.init(frames: Array(0..<frameCount), frameTimes: Array(repeating: time, count: frameCount), loops: loops)
    }

    var duration: TimeInterval { frameTimes.reduce(0, +) }
}

/// A clip playing from a moment in time.
struct Playback: Equatable {
    let clip: Clip
    let startedAt: Date

    /// The art frame showing at `now`, or nil once a clip that does not loop has finished.
    func frame(at now: Date) -> Int? {
        var elapsed = max(0, now.timeIntervalSince(startedAt))
        if clip.loops {
            elapsed = elapsed.truncatingRemainder(dividingBy: clip.duration)
        }
        for (step, time) in clip.frameTimes.enumerated() {
            if elapsed < time { return clip.frames[step] }
            elapsed -= time
        }
        return nil
    }

    func isFinished(at now: Date) -> Bool { frame(at: now) == nil }
}
