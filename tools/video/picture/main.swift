// Draws the picture of a TikTok video: 20 seconds (46 for the music video), vertical, with the cats drawn
// from the app's own sprites, sitting on the Dock of a real desktop screenshot.
// Each video's own scene and captions are in its file, such as tools/video/2026-12-01-cursor.swift. Run it
// through the video's script, such as 2026-12-01-cursor.sh, which builds it and encodes the output with ffmpeg.
//
//   picture <repo> <screenshot> [cursor|coats|sphynx|yarn|install|music|mouse|panic|glowup|dangle|morph|grounded|blowup|vfx] [stages-dir]
//       raw RGBA frames, 1080x1920 at FPS frames a second (60 by default), to standard output. The Sphynx video needs the stage sprites, and
//       the install video needs the app icon, both drawn into stages-dir by the video's script. The morph video
//       needs its footage, and the play fight video its photo, which their scripts put there.

import AppKit
import CoreGraphics
import CoreText
import Foundation
import ImageIO

// MARK: - Arguments

let arguments = CommandLine.arguments
guard (3...5).contains(arguments.count),
    let chosen = (videos + referenceVideos).first(where: { $0.name == (arguments.count >= 4 ? arguments[3] : "cursor") })
else {
    let names = videos.map(\.name).joined(separator: "|")
    FileHandle.standardError.write("usage: picture <repo> <screenshot> [\(names)] [stages-dir]\n".data(using: .utf8)!)
    exit(2)
}
/// The video being drawn. A plain global, as a `guard let` binding is not visible in the other files.
let video = chosen
let repo = URL(fileURLWithPath: arguments[1])
/// Sprites drawn only for the videos, from tools/video/stages, when the app's asset catalog has no such image.
let stages = arguments.count == 5 ? URL(fileURLWithPath: arguments[4]) : nil

// MARK: - Main

if let golden = environment["GOLDEN"] {
    writeGolden(to: golden)
    exit(0)
}

let desktop = loadImage(URL(fileURLWithPath: arguments[2]))
let screenHeight = Double(desktop.height) / pixelsPerPoint
// A 9:16 crop from the left edge, which keeps the whole of the Dock in the screenshot.
let screen = CGSize(width: screenHeight * width / height, height: screenHeight)
guard Double(desktop.width) / pixelsPerPoint >= screen.width else {
    fatalError("The screenshot is too narrow for 9:16")
}

let ctx = CGContext(
    data: nil, width: videoWidth, height: videoHeight, bitsPerComponent: 8, bytesPerRow: videoWidth * 4,
    space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!

let only = environment["FRAME"].flatMap(Int.init)
/// Where to stop, in seconds, to draw only an opening.
let end = min(video.length, environment["UNTIL"].flatMap(Double.init) ?? video.length)
for n in only.map({ [$0] }) ?? Array(0..<Int(end * fps)) {
    let t = Double(n) / fps
    render(t, desktop: desktop, screen: screen, ctx: ctx)
    if writesReference {
        dump(frame: n, t: t, shot: video.scene(t), caption: laidCaptions.lastIndex(where: { $0.0 <= t }))
        writePNG(frame: n, ctx: ctx)
    } else {
        fwrite(ctx.data!, 1, videoWidth * videoHeight * 4, stdout)
    }
}
fflush(stdout)
