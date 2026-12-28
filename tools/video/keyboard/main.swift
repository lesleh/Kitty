// Puts a cat from the app onto the keys of a real MacBook keyboard, in a photo or in every frame of a video.
// Run it through tools/video/keyboard.sh, which builds it and moves frames in and out with ffmpeg.
//
//   keyboard calibrate <frame.png> <out-dir> [--keys points.json]
//       finds the keyboard: writes calibration.json and check.png, the frame with the fitted keys drawn on
//   keyboard photo <repo> <photo> <out.jpg> [look options] [--keys points.json]
//       calibrates the photo, draws the cat into it, and writes the calibration beside out.jpg
//   keyboard track <out-dir> < frames.gray
//       follows the keyboard through a video's frames, one byte a pixel: writes track.txt, a homography a line
//   keyboard render <repo> <out-dir> [look options] < frames.rgb > frames.rgb
//       draws the cat into each tracked frame, raw RGB in and out
//
// Look options: --coat ginger, --pose sit-0 (or an animation such as sit), --eyes auto|open|happy|closed|none,
// --at 6.75,2.6 (key units: u along the rows from the left edge, v from the function row towards you),
// --size 2.6 (key units; the app's own size is about 1.35), --lift 0, --tilt 19 (degrees the screen leans back),
// --facing screen|camera, --focal <pixels> or --focal35 <mm>, --fps 30, --sprite-fps 3.
//
// Calibration reads the key labels, so the labels must be lit or light enough to read in the first frame.
// points.json, a map from labels such as "G" or "F5" to [x, y] pixels, replaces the reading.

import Foundation

func fail(_ message: String) -> Never {
    FileHandle.standardError.write((message + "\n").data(using: .utf8)!)
    exit(1)
}

func say(_ message: String) {
    FileHandle.standardError.write((message + "\n").data(using: .utf8)!)
}

/// What calibration found, saved for the later steps.
struct Saved: Codable {
    var width: Int
    var height: Int
    var homography: [Double]
    var focal: Double?
    var focal35: Double?
}

func savedPath(_ dir: String) -> String { dir + "/calibration.json" }

func load(_ dir: String) -> Saved {
    guard let data = FileManager.default.contents(atPath: savedPath(dir)),
        let saved = try? JSONDecoder().decode(Saved.self, from: data)
    else { fail("No calibration in \(dir): run calibrate first") }
    return saved
}

/// Options after the positional arguments, as `--name value`.
func options(_ arguments: ArraySlice<String>) -> [String: String] {
    var out: [String: String] = [:]
    var i = arguments.startIndex
    while i < arguments.endIndex {
        let key = arguments[i]
        guard key.hasPrefix("--"), i + 1 < arguments.endIndex else { fail("Expected --name value at \(key)") }
        out[String(key.dropFirst(2))] = arguments[i + 1]
        i += 2
    }
    return out
}

func look(_ opts: [String: String]) -> Look {
    var look = Look()
    if let v = opts["coat"] { look.coat = v }
    if let v = opts["pose"] { look.pose = v }
    if let v = opts["eyes"] { look.eyes = v }
    if let v = opts["at"] {
        let parts = v.split(separator: ",").compactMap { Double($0) }
        guard parts.count == 2 else { fail("--at needs u,v") }
        look.at = (parts[0], parts[1])
    }
    if let v = opts["size"].flatMap(Double.init) { look.size = v }
    if let v = opts["lift"].flatMap(Double.init) { look.lift = v }
    if let v = opts["tilt"].flatMap(Double.init) { look.tilt = v }
    if let v = opts["facing"] {
        guard let f = Facing(rawValue: v) else { fail("--facing is screen or camera") }
        look.facing = f
    }
    if let v = opts["sprite-fps"].flatMap(Double.init) { look.spriteFPS = v }
    if let v = opts["act"] {
        guard let act = Act(rawValue: v) else { fail("--act is pat, jump or pounce") }
        look.act = act
    }
    return look
}

/// The focal length: given, then measured from the keys, then from the photo's EXIF, then a phone's usual lens.
func focal(_ opts: [String: String], saved: Saved, measured: Double?) -> Double {
    let w = Double(saved.width)
    let h = Double(saved.height)
    if let f = opts["focal"].flatMap(Double.init) { return f }
    if let mm = opts["focal35"].flatMap(Double.init) { return Lens.guess(width: w, height: h, mm35: mm) }
    if let f = measured { return f }
    if let mm = saved.focal35 { return Lens.guess(width: w, height: h, mm35: mm) }
    say("Could not measure the focal length: guessing a 26 mm lens. Pass --focal35 if the shot used another.")
    return Lens.guess(width: w, height: h)
}

/// Each frame's homography, smoothed over time so the cat does not shake with the tracking's last fraction of a
/// pixel.
func smoothed(_ track: [Matrix], sigma: Double) -> [Matrix] {
    guard sigma > 0, track.count > 2 else { return track }
    let reach = Int(ceil(sigma * 3))
    let landed = track.map { h in handles.map { apply(h, $0) } }
    return track.indices.map { i in
        var sum = [(Double, Double)](repeating: (0, 0), count: handles.count)
        var total = 0.0
        for j in max(0, i - reach)...min(track.count - 1, i + reach) {
            let w = exp(-Double((j - i) * (j - i)) / (2 * sigma * sigma))
            total += w
            for k in handles.indices {
                sum[k].0 += landed[j][k].0 * w
                sum[k].1 += landed[j][k].1 * w
            }
        }
        return homography(handles, sum.map { ($0.0 / total, $0.1 / total) })
    }
}

let arguments = CommandLine.arguments
guard arguments.count >= 2 else { fail("Usage: keyboard calibrate|track|render ...") }

switch arguments[1] {
case "calibrate":
    guard arguments.count >= 4 else { fail("Usage: keyboard calibrate <frame.png> <out-dir> [--keys points.json]") }
    let path = arguments[2]
    let dir = arguments[3]
    let opts = options(arguments[4...])
    guard let frame = Picture.load(path, channels: 3) else { fail("Cannot read \(path)") }
    var given: [Read] = []
    if let keys = opts["keys"] {
        guard let data = FileManager.default.contents(atPath: keys),
            let points = try? JSONDecoder().decode([String: [Double]].self, from: data)
        else { fail("Cannot read \(keys)") }
        given = points.map { Read(label: $0.key.uppercased(), x: $0.value[0], y: $0.value[1]) }
    }
    guard let calibration = calibrate(frame, given: given) else {
        fail("Found too few key labels to place the keyboard. Mark some by hand with --keys.")
    }
    let w = Double(frame.width)
    let h = Double(frame.height)
    let focal = Lens.focal(from: [calibration.homography], width: w, height: h)
    let saved = Saved(
        width: frame.width, height: frame.height, homography: calibration.homography, focal: focal,
        focal35: Picture.focal35(path))
    try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
    try! JSONEncoder().encode(saved).write(to: URL(fileURLWithPath: savedPath(dir)))
    let lens = Lens(focal: focal ?? Lens.guess(width: w, height: h), width: w, height: h)
    let check = drawCheck(frame, calibration, pose: Pose(homography: calibration.homography, lens: lens))
    Picture(cgImage: check, channels: 3).save(dir + "/check.png")
    let labels = calibration.kept.map(\.label).sorted().joined(separator: " ")
    say("Kept \(calibration.kept.count) of \(Set(calibration.seen.map(\.read)).count) labels read: \(labels)")
    say(focal.map { String(format: "Focal length from the keys: %.0f pixels", $0) } ?? "Focal length: unknown")

case "photo":
    guard arguments.count >= 5 else { fail("Usage: keyboard photo <repo> <photo> <out.jpg> [options]") }
    let (repo, path, out) = (arguments[2], arguments[3], arguments[4])
    let opts = options(arguments[5...])
    guard var frame = Picture.load(path, channels: 3) else { fail("Cannot read \(path)") }
    var given: [Read] = []
    if let keys = opts["keys"] {
        guard let data = FileManager.default.contents(atPath: keys),
            let points = try? JSONDecoder().decode([String: [Double]].self, from: data)
        else { fail("Cannot read \(keys)") }
        given = points.map { Read(label: $0.key.uppercased(), x: $0.value[0], y: $0.value[1]) }
    }
    guard let calibration = calibrate(frame, given: given) else {
        fail("Found too few key labels to place the keyboard. Mark some by hand with --keys.")
    }
    let w = Double(frame.width)
    let h = Double(frame.height)
    let saved = Saved(
        width: frame.width, height: frame.height, homography: calibration.homography,
        focal: Lens.focal(from: [calibration.homography], width: w, height: h), focal35: Picture.focal35(path))
    let lens = Lens(focal: focal(opts, saved: saved, measured: saved.focal), width: w, height: h)
    let pose = Pose(homography: calibration.homography, lens: lens)
    let style = look(opts)
    let light = Light.read(frame, pose: pose, look: style)
    let sprite = poseFrames(repo: repo, look: style)[0]
    let blur =
        (Sharpness.blur(frame.gray, calibration.homography) ?? 0)
        * (opts["motion-blur"].flatMap(Double.init) ?? 1)
    draw(prepare(sprite, light), into: &frame, pose: pose, look: style, seed: 1, blur: blur)
    frame.save(out)
    let base = (out as NSString).deletingPathExtension
    let check = drawCheck(Picture.load(path, channels: 3)!, calibration, pose: pose, tilt: style.tilt)
    Picture(cgImage: check, channels: 3).save(base + "-check.png")
    say(
        String(
            format: "Kept %d labels. Focal length %.0f pixels. Camera blur %.2f pixels.", calibration.kept.count,
            lens.focal, blur))
    say(
        String(
            format: "Light: gain %.2f %.2f %.2f, rim %.2f %.2f %.2f at %.2f", light.gain[0], light.gain[1],
            light.gain[2], light.rim[0], light.rim[1], light.rim[2], light.rimStrength))

case "track":
    guard arguments.count >= 3 else { fail("Usage: keyboard track <out-dir> < frames.gray") }
    let dir = arguments[2]
    let saved = load(dir)
    let size = saved.width * saved.height
    var tracker: Tracker?
    var sharpness = Sharpness()
    var lines: [String] = []
    var count = 0
    while true {
        let data = FileHandle.standardInput.readData(ofLength: size)
        guard data.count == size else { break }
        let frame = Picture(raw: data, width: saved.width, height: saved.height, channels: 1)
        if tracker == nil { tracker = Tracker(first: frame, homography: saved.homography) }
        let h = tracker!.next(frame)
        sharpness.add(frame, h)
        lines.append(h.map { String(format: "%.12g", $0) }.joined(separator: " "))
        count += 1
        if count % 30 == 0 { say("Tracked \(count) frames") }
    }
    try! (lines.joined(separator: "\n") + "\n").write(toFile: dir + "/track.txt", atomically: true, encoding: .utf8)
    let blurs = sharpness.blurs
    try! (blurs.map { String(format: "%.3f", $0) }.joined(separator: "\n") + "\n")
        .write(toFile: dir + "/blur.txt", atomically: true, encoding: .utf8)
    say("Tracked \(count) frames")
    say(
        String(
            format: "Camera blur: up to %.1f pixels, %.1f on average", blurs.max() ?? 0,
            blurs.reduce(0, +) / Double(max(1, blurs.count))))

case "render":
    guard arguments.count >= 4 else { fail("Usage: keyboard render <repo> <out-dir> [options] < frames.rgb") }
    let (repo, dir) = (arguments[2], arguments[3])
    let opts = options(arguments[4...])
    let saved = load(dir)
    guard let text = try? String(contentsOfFile: dir + "/track.txt", encoding: .utf8) else {
        fail("No track.txt in \(dir): run track first")
    }
    var track = text.split(separator: "\n").map { $0.split(separator: " ").compactMap { Double($0) } }
    let w = Double(saved.width)
    let h = Double(saved.height)
    let measured = Lens.focal(from: stride(from: 0, to: track.count, by: 5).map { track[$0] }, width: w, height: h)
    let lens = Lens(focal: focal(opts, saved: saved, measured: measured), width: w, height: h)
    say(String(format: "Focal length %.0f pixels", lens.focal))
    track = smoothed(track, sigma: opts["smooth"].flatMap(Double.init) ?? 1)
    let style = look(opts)
    let fps = opts["fps"].flatMap(Double.init) ?? 30
    // The camera's blur in each frame, times --motion-blur (1 by default, 0 for none).
    let blurScale = opts["motion-blur"].flatMap(Double.init) ?? 1
    let blurs = ((try? String(contentsOfFile: dir + "/blur.txt", encoding: .utf8)) ?? "")
        .split(separator: "\n").compactMap { Double($0) }.map { $0 * blurScale }
    let sprites = style.act == nil ? poseFrames(repo: repo, look: style) : []
    var prepared: [Prepared] = []
    var light: Light?
    // An act's sprites, made the first time each is needed, and the heart.
    var cache: [String: Prepared] = [:]
    var heart: Prepared?
    let size = saved.width * saved.height * 3
    var index = 0
    while true {
        let data = FileHandle.standardInput.readData(ofLength: size)
        guard data.count == size else { break }
        var frame = Picture(raw: data, width: saved.width, height: saved.height, channels: 3)
        let pose = Pose(homography: track[min(index, track.count - 1)], lens: lens)
        if light == nil {
            // The room's light, read once, so the cat does not flicker with the camera's exposure.
            light = Light.read(frame, pose: pose, look: style)
            prepared = sprites.map { prepare($0, light!) }
        }
        let blur = index < blurs.count ? blurs[index] : 0
        if let act = style.act {
            let beat = act.beat(at: Double(index) / fps)
            if cache[beat.key] == nil {
                let sprite = catSprite(
                    repo: repo, coat: style.coat, frame: beat.frame, eyes: beat.eyes, mouth: beat.mouth,
                    flipped: beat.flipped)
                cache[beat.key] = prepare(sprite, light!)
            }
            var moment = style
            moment.at.u += beat.shift
            moment.lift += beat.lift * style.size / 32
            draw(cache[beat.key]!, into: &frame, pose: pose, look: moment, seed: index, blur: blur)
            if beat.heart {
                if heart == nil {
                    // Stands where the sitting cat does, so it stays put while he hops.
                    let sitting = catSprite(repo: repo, coat: style.coat, frame: "sit-0", eyes: "none")
                    heart = prepare(
                        heartSprite(repo: repo, coat: style.coat, cat: sitting), light!,
                        foot: footRow(sitting) + heartRowsAbove)
                }
                var still = style
                still.at.u += beat.shift
                draw(heart!, into: &frame, pose: pose, look: still, seed: index, blur: blur, shadows: false)
            }
        } else {
            let which = Int(Double(index) / fps * style.spriteFPS) % prepared.count
            draw(prepared[which], into: &frame, pose: pose, look: style, seed: index, blur: blur)
        }
        FileHandle.standardOutput.write(frame.bytes)
        index += 1
    }
    say("Drew \(index) frames")
    // What the soundtrack plays, and when, for the sound step.
    let cues = style.act?.cues(seconds: Double(index) / fps) ?? String(format: "length %.3f\n", Double(index) / fps)
    try! cues.write(toFile: dir + "/cues.txt", atomically: true, encoding: .utf8)

default:
    fail("Unknown step \(arguments[1])")
}
