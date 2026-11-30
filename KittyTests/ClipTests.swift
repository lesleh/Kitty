import Foundation
import Testing

@testable import Kitty

struct ClipTests {
    private let start = Date(timeIntervalSinceReferenceDate: 0)

    @Test func showsEachFrameForItsTimeThenFinishes() {
        let playback = Playback(clip: Clip(frames: [3, 1], frameTimes: [0.2, 0.1]), startedAt: start)
        #expect(playback.frame(at: start) == 3)
        #expect(playback.frame(at: start + 0.19) == 3)
        #expect(playback.frame(at: start + 0.2) == 1)
        #expect(playback.frame(at: start + 0.29) == 1)
        #expect(playback.frame(at: start + 0.31) == nil)
        #expect(playback.isFinished(at: start + 0.31))
    }

    @Test func loopsForever() {
        let playback = Playback(clip: Clip(frameCount: 4, every: 0.15, loops: true), startedAt: start)
        #expect(playback.frame(at: start + 0.14) == 0)
        #expect(playback.frame(at: start + 0.46) == 3)
        #expect(playback.frame(at: start + 0.61) == 0)
        #expect(playback.frame(at: start + 60.16) == 1)
    }

    @Test func showsTheFirstFrameBeforeItStarts() {
        let playback = Playback(clip: Clip(frameCount: 2, every: 1), startedAt: start)
        #expect(playback.frame(at: start - 5) == 0)
    }
}
