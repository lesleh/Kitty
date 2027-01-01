#if DEBUG
    import AppKit
    import Foundation

    /// Where the cursor goes in a filmed take: keys at seconds from the start, as offsets from the cat's eyes when
    /// the take starts, in points with y pointing up. The cursor eases from each key to the next. Two keys in the
    /// same place hold it still.
    struct FilmScript {
        struct Key {
            let at: TimeInterval
            let x: CGFloat
            let y: CGFloat
        }

        /// A sound the app plays at a moment in the take.
        struct Cue {
            let at: TimeInterval
            let sound: String
        }

        let keys: [Key]
        var cues: [Cue] = []

        var duration: TimeInterval { (keys.last?.at ?? 0) + 1 }

        func offset(at t: TimeInterval) -> CGVector {
            guard let first = keys.first else { return .zero }
            if t <= first.at { return CGVector(dx: first.x, dy: first.y) }
            for (a, b) in zip(keys, keys.dropFirst()) where t < b.at {
                let u = (t - a.at) / (b.at - a.at)
                let eased = u * u * (3 - 2 * u)
                return CGVector(dx: a.x + (b.x - a.x) * eased, dy: a.y + (b.y - a.y) * eased)
            }
            let last = keys[keys.count - 1]
            return CGVector(dx: last.x, dy: last.y)
        }

        /// The take for the screen-morph video, timed so the first pounce is mid-leap at `frameZero` and the
        /// second at `frameZero + 14`, on the music's drop. The swats hit on the beat.
        static let frameZero: TimeInterval = 2.92
        /// The part of the take the video uses from the phone: the second before the first pounce, which ends the
        /// video, and the 2 seconds after it, which start it.
        static let footage = (frameZero - 1)...(frameZero + 2)
        /// Where the first pounce puts the cat's eyes, from where they start.
        static let landsAt: CGFloat = -130
        static let take: FilmScript = {
            let t = frameZero
            let l = landsAt
            let k = Key.init
            return FilmScript(
                keys: [
                    // Parked far off, then over her head and down into the pounce zone on the left, clear of the
                    // swat zone. Close to her, so she lands 130 points left and stays right of the Xcode icon.
                    k(0, 360, 260), k(0.5, 360, 260), k(0.85, l - 30, 90), k(1, l - 30, 10),
                    // A nudge mid-leap, so she does not knead the cursor she lands next to. She lands 30 points short of
                    // it. Swats hitting at 1, 2.5, 4 and 5.5 seconds: each starts as the cursor moves, 0.21 seconds
                    // before the paw hits.
                    k(t + 0.03, l - 30, 10), k(t + 0.18, l - 30, 14),
                    k(t + 0.79, l - 30, 14), k(t + 1.09, l - 70, 5),
                    k(t + 2.29, l - 70, 5), k(t + 2.69, l - 80, 0),
                    k(t + 3.79, l - 80, 0), k(t + 4.09, l + 60, 0),
                    k(t + 5.29, l + 60, 0), k(t + 5.59, l + 30, 0),
                    // Onto her face, where she kneads, still inside the last swat's rest so it does not start another.
                    k(t + 6, l + 30, 0), k(t + 6.3, l, 15), k(t + 9.5, l, 15),
                    // Up over her ears, across above the swat zone, and down into the pounce zone on the right.
                    k(t + 10, l, 140), k(t + 11.3, 30, 120), k(t + 12.08, 30, 10),
                    // Another nudge mid-leap, then a swat hitting at 15 seconds, then held.
                    k(t + 13.9, 30, 10), k(t + 14.05, 30, 14),
                    k(t + 14.79, 30, 14), k(t + 15.09, 60, 0), k(t + 17, 60, 0),
                ],
                // A tink to start recording, and a pop to stop. The pop is on the recording, so it lines the footage
                // up with the log.
                cues: [Cue(at: 0.5, sound: "Tink"), Cue(at: footage.upperBound + 0.05, sound: "Pop")])
        }()
    }

    /// A scripted take for filming the real app with a phone, in debug builds only. Launched with `-film YES`, the
    /// cat sits still in `FilmTake.origin(on:width:)` until the take starts. Then the cursor follows `FilmScript.take`,
    /// the cat's random choices are fixed, and it does not walk off, run or wash, so every take plays the same way.
    /// Every tick is logged, so a video can draw the take as it was filmed.
    final class FilmTake {
        static var isRequested: Bool { UserDefaults.standard.bool(forKey: "film") }

        /// Seconds from launch to the take, given by `-filmLeadIn`. The cat sits still until then.
        static var leadIn: TimeInterval { max(UserDefaults.standard.double(forKey: "filmLeadIn"), 2) }

        /// Where the cat's window, `width` wide, starts a take: on top of the Dock, as far right as the cat can sit,
        /// beside the Trash. A 128-point cat is where `home` puts it in `tools/video/desktop.webp`. Measured from
        /// the Dock's end, the start stays by the Trash however many apps are open. The script was planned for a
        /// cat of that size: the calico is wider, so she and the cursor end up 56 points further left.
        static func origin(on shelf: Shelf, width: CGFloat) -> CGPoint {
            CGPoint(x: shelf.span.upperBound - width, y: shelf.ground)
        }

        /// The cat's tuning for a take: it stays where its pounces put it.
        static func tuning(_ tuning: CatTuning) -> CatTuning {
            var tuning = tuning
            tuning.shortestWalk = .greatestFiniteMagnitude
            tuning.shortestZoom = .greatestFiniteMagnitude
            tuning.timeBetweenGrooms = 3600...3600
            tuning.timeBetweenBleps = 3600...3600
            tuning.timeBetweenNaps = [:]
            tuning.sleepSpread = 1...1
            tuning.wakeDelay = 0...0
            // The script parks the cursor 1.72 seconds before each leap, so the wind-up starts early enough to
            // leap on the beat however long it is.
            tuning.pounceAfter = max(0, 1.72 - tuning.pounceWindUp.duration)
            return tuning
        }

        /// A brain for a take, made afresh when the take starts so every take starts the same way.
        static func makeBrain(_ cat: Cat, now: Date) -> Brain {
            Cat(tuning: tuning(cat.tuning)).makeBrain(now: now, random: Randomness(SplitMix(state: 1)))
        }

        let script: FilmScript
        /// Where the log is written when the take ends.
        let url: URL
        private let startsAt: Date
        private var eyes: CGPoint?
        private var cuesPlayed = 0
        private var lines: [String] = []

        init(script: FilmScript = .take, leadIn: TimeInterval = FilmTake.leadIn, now: Date) {
            self.script = script
            startsAt = now + leadIn
            let stamp = ISO8601DateFormatter().string(from: now).replacingOccurrences(of: ":", with: "-")
            url = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
                .appendingPathComponent("film-\(stamp).jsonl")
        }

        /// Seconds into the take, negative during the lead-in.
        func time(_ now: Date) -> TimeInterval { now.timeIntervalSince(startsAt) }

        var isOver: Bool { time(.now) > script.duration }

        /// Whether the take has moved the cursor yet.
        var hasStarted: Bool { eyes != nil }

        /// Puts the cursor where the script has it, and plays any cue that is due. `catEyes` is where the cat's eyes
        /// are, in screen points with y up.
        func moveCursor(now: Date, catEyes: CGPoint) {
            let t = time(now)
            guard t >= 0, let mainHeight = NSScreen.screens.first?.frame.height else { return }
            while cuesPlayed < script.cues.count, script.cues[cuesPlayed].at <= t {
                NSSound(named: script.cues[cuesPlayed].sound)?.play()
                cuesPlayed += 1
            }
            let from = eyes ?? catEyes
            eyes = from
            let offset = script.offset(at: t)
            CGWarpMouseCursorPosition(CGPoint(x: from.x + offset.dx, y: mainHeight - (from.y + offset.dy)))
        }

        /// Logs one tick: what the cat looked like, where its window was and where the cursor was.
        func record(now: Date, pose: Pose, window: CGRect, cursor: CGPoint, pet: Pet) {
            let t = time(now)
            guard t >= 0 else { return }
            lines.append(Self.line(t: t, pose: pose, window: window, cursor: cursor, pet: pet))
        }

        func save() throws {
            try FileManager.default.createDirectory(
                at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try (lines.joined(separator: "\n") + "\n").write(to: url, atomically: true, encoding: .utf8)
        }

        /// One tick as a line of JSON. Positions are screen points with y up.
        static func line(t: TimeInterval, pose: Pose, window: CGRect, cursor: CGPoint, pet: Pet) -> String {
            var eyes: Any = NSNull()
            switch pose.eyes {
            case .open(let gaze): eyes = ["open": [gaze.x, gaze.y]]
            case .named(let name): eyes = ["named": name.rawValue]
            case nil: break
            }
            let fields: [String: Any] = [
                "t": (t * 1000).rounded() / 1000,
                "pet": pet.rawValue,
                "window": [window.minX, window.minY, window.width, window.height],
                "cursor": [cursor.x, cursor.y],
                "animation": pose.animation.rawValue,
                "frame": pose.frame,
                "flipped": pose.isFlipped,
                "eyes": eyes,
                "mouth": pose.mouth?.rawValue ?? NSNull(),
                "effects": pose.effects.map(\.rawValue),
                "effectsRise": pose.effectsRise,
                "offsetX": pose.offsetX,
                "lift": pose.lift,
                "hops": pose.hops,
            ]
            let data = (try? JSONSerialization.data(withJSONObject: fields, options: [.sortedKeys])) ?? Data()
            return String(decoding: data, as: UTF8.self)
        }
    }

    /// A small seeded random number generator, so every take makes the same random choices.
    struct SplitMix: RandomNumberGenerator {
        var state: UInt64

        mutating func next() -> UInt64 {
            state &+= 0x9e37_79b9_7f4a_7c15
            var z = state
            z = (z ^ (z >> 30)) &* 0xbf58_476d_1ce4_e5b9
            z = (z ^ (z >> 27)) &* 0x94d0_49bb_1331_11eb
            return z ^ (z >> 31)
        }
    }
#endif
