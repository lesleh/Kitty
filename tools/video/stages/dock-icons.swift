// Writes the icons for the Dock in picture/dock.swift, from the apps on this Mac, as dock-<name>.png at 256 by
// 256 pixels:
//
//     swift tools/video/stages/dock-icons.swift <out-dir>
//
// The icons are Apple's, like desktop.webp, so they go in the build folder and are never committed. Any Mac with
// the default apps can make them.

import AppKit

let apps: [(name: String, path: String)] = [
    ("finder", "/System/Library/CoreServices/Finder.app"),
    ("apps", "/System/Applications/Apps.app"),
    ("safari", "/Applications/Safari.app"),
    ("messages", "/System/Applications/Messages.app"),
    ("mail", "/System/Applications/Mail.app"),
    ("maps", "/System/Applications/Maps.app"),
    ("photos", "/System/Applications/Photos.app"),
    ("facetime", "/System/Applications/FaceTime.app"),
    ("calendar", "/System/Applications/Calendar.app"),
    ("notes", "/System/Applications/Notes.app"),
    ("music", "/System/Applications/Music.app"),
    ("settings", "/System/Applications/System Settings.app"),
]
let trash = "/System/Library/CoreServices/Dock.app/Contents/Resources/s-trashempty@2x.png"

let out = URL(fileURLWithPath: CommandLine.arguments[1])
try FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)

/// Draws an image into a 256-pixel square and writes it as a PNG.
func write(_ image: NSImage, to name: String) throws {
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: 256, pixelsHigh: 256, bitsPerSample: 8, samplesPerPixel: 4,
        hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    image.draw(in: NSRect(x: 0, y: 0, width: 256, height: 256))
    NSGraphicsContext.restoreGraphicsState()
    try rep.representation(using: .png, properties: [:])!.write(to: out.appendingPathComponent("dock-\(name).png"))
}

for app in apps {
    // Safari is a link into a system volume.
    let path = URL(fileURLWithPath: app.path).resolvingSymlinksInPath().path
    guard FileManager.default.fileExists(atPath: path) else { fatalError("This Mac has no \(app.path)") }
    // The app's own icon file, which has the default light look. NSWorkspace follows the Mac's icon style, so
    // in dark mode it gives the dark icons.
    guard let bundle = Bundle(path: path),
        let file = bundle.object(forInfoDictionaryKey: "CFBundleIconFile") as? String,
        let icon = bundle.image(forResource: file)
    else { fatalError("\(app.path) has no icon file") }
    try write(icon, to: app.name)
}
guard let bin = NSImage(contentsOfFile: trash) else { fatalError("This Mac has no \(trash)") }
try write(bin, to: "trash")
