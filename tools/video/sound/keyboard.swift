// The soundtrack for a clip from keyboard.sh: the theme, cut to the clip's length, with the sounds of the cat's
// act. Both come from the cues file that the keyboard tool writes, named by KEYBOARD_CUES.

import Foundation

struct KeyboardScore: Video {
    let name = "keyboard"

    /// The cues file's lines, each a name and numbers, such as "length 4.7" or "pounce 0.28 1 1.5".
    var cues: [(String, [Double])] {
        guard let path = ProcessInfo.processInfo.environment["KEYBOARD_CUES"],
            let text = try? String(contentsOfFile: path, encoding: .utf8)
        else { return [] }
        return text.split(separator: "\n").compactMap { line in
            let words = line.split(separator: " ")
            guard let name = words.first else { return nil }
            return (String(name), words.dropFirst().compactMap { Double($0) })
        }
    }

    var length: Double { cues.first { $0.0 == "length" }?.1.first ?? duration }

    func addEffects(to effects: Effects) {
        for (name, times) in cues {
            switch (name, times.count) {
            case ("pounce", 3): effects.pounce(wiggle: times[0], leap: times[1], landing: times[2])
            case ("pat", 1): effects.pop(times[0])
            default: continue
            }
        }
    }

    /// The theme from its start, fading out over the clip's last 0.4 seconds.
    func musicParts(_ parts: Set<Part>) -> Track {
        let theme = music(parts)
        let end = length
        let out = Track(seconds: end)
        for i in out.samples.indices where i < theme.samples.count {
            let fade = min(1, (end - Double(i) / sampleRate) / 0.4)
            out.samples[i] = theme.samples[i] * Float(fade)
        }
        return out
    }
}
