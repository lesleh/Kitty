// Reference output for the TypeScript composer in tools/composer, which checks its port against these.
//
//   DUMP=<file>    each frame's shot as one line of JSON
//   PNG=<dir>      each frame as <dir>/<frame>.png
//   GOLDEN=<file>  the maths helpers' results for set inputs, as JSON, then exits
//
// With DUMP or PNG set, the picture writes no raw frames to standard output.

import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

/// Videos only for checking the composer, such as the test card in testcard.swift.
#if REFERENCE
let referenceVideos: [any Video] = [TestCardVideo()]
#else
let referenceVideos: [any Video] = []
#endif

let environment = ProcessInfo.processInfo.environment
let dumpPath = environment["DUMP"]
let pngFolder = environment["PNG"]
/// Whether the picture writes reference output rather than raw frames.
let writesReference = dumpPath != nil || pngFolder != nil

/// A value as JSON, read through `Mirror` so the shot's types need no changes. Closures come out as "function".
func json(_ value: Any) -> String {
    switch value {
    case let v as Double: return number(v)
    case let v as CGFloat: return number(Double(v))
    case let v as Float: return number(Double(v))
    case let v as Int: return String(v)
    case let v as Bool: return v ? "true" : "false"
    case let v as String: return quoted(v)
    default: break
    }
    if CFGetTypeID(value as AnyObject) == CGColor.typeID {
        let colour = value as! CGColor
        return "[" + (colour.components ?? []).map { number(Double($0)) }.joined(separator: ",") + "]"
    }
    let mirror = Mirror(reflecting: value)
    switch mirror.displayStyle {
    case .optional:
        return mirror.children.first.map { json($0.value) } ?? "null"
    case .collection, .set, .tuple:
        return "[" + mirror.children.map { json($0.value) }.joined(separator: ",") + "]"
    case .enum:
        // A case with no payload is its name. A case with one is an object of its name and payload.
        guard let payload = mirror.children.first else { return quoted(String(describing: value)) }
        return "{\(quoted(payload.label ?? "")):\(json(payload.value))}"
    case .struct, .class:
        var fields = ["\"type\":\(quoted(String(describing: type(of: value))))"]
        // Computed properties are not in the mirror, so a layer's depth is added by hand.
        if let layer = value as? any Layer { fields.append("\"depth\":\(quoted(String(describing: layer.depth)))") }
        for child in mirror.children {
            guard let label = child.label else { continue }
            fields.append("\(quoted(label)):\(json(child.value))")
        }
        return "{" + fields.joined(separator: ",") + "}"
    default:
        if String(describing: type(of: value)).contains("->") { return "\"function\"" }
        return quoted(String(describing: value))
    }
}

func number(_ v: Double) -> String {
    v.isFinite ? "\(v)" : v.isNaN ? "null" : quoted(v > 0 ? "inf" : "-inf")
}

func quoted(_ s: String) -> String {
    var out = "\""
    for scalar in s.unicodeScalars {
        switch scalar {
        case "\"": out += "\\\""
        case "\\": out += "\\\\"
        case "\n": out += "\\n"
        default:
            if scalar.value < 0x20 {
                out += String(format: "\\u%04x", scalar.value)
            } else {
                out.unicodeScalars.append(scalar)
            }
        }
    }
    return out + "\""
}

/// Opens the scene dump, if asked for.
let dumpFile: FileHandle? = dumpPath.map { path in
    FileManager.default.createFile(atPath: path, contents: nil)
    return FileHandle(forWritingAtPath: path)!
}

/// Writes frame `n`'s shot, and the index of the caption on screen, to the scene dump.
func dump(frame n: Int, t: Double, shot: Shot, caption: Int?) {
    guard let dumpFile else { return }
    let line =
        "{\"frame\":\(n),\"t\":\(number(t)),\"caption\":\(caption.map(String.init) ?? "null"),"
        + "\"shot\":\(json(shot))}\n"
    dumpFile.write(line.data(using: .utf8)!)
}

/// Writes the frame in `ctx` as a PNG named after its number.
func writePNG(frame n: Int, ctx: CGContext) {
    guard let pngFolder else { return }
    let url = URL(fileURLWithPath: pngFolder).appendingPathComponent(String(format: "%04d.png", n))
    guard let image = ctx.makeImage(),
        let destination = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)
    else { fatalError("Cannot write \(url.path)") }
    CGImageDestinationAddImage(destination, image, nil)
    guard CGImageDestinationFinalize(destination) else { fatalError("Cannot write \(url.path)") }
}

/// The maths helpers' results over a spread of inputs, for the composer's unit tests.
func writeGolden(to file: String) {
    let ts = stride(from: -0.25, through: 1.25, by: 0.0625).map { $0 }
    let keys = [Key(0, 306, 668), Key(0.2, 352, 596, easeOut), Key(1.5, 334, 606), Key(1.75, 300, 672, easeIn)]
    let times = stride(from: -0.5, through: 2.5, by: 0.05).map { $0 }
    var out: [String] = []
    func add(_ name: String, _ values: [Any]) { out.append("\(quoted(name)):\(json(values))") }
    add("hash", ((-50...1000).map { $0 } + [Int.max, Int.min, 2_654_435_761]).map { [$0, hash($0)] as [Any] })
    add("t", ts)
    add("easeInOut", ts.map(easeInOut))
    add("easeOut", ts.map(easeOut))
    add("easeIn", ts.map(easeIn))
    add("easeOutBack", ts.map(easeOutBack))
    add("times", times)
    add("ramp", times.map { ramp($0, 0.5, 1.5, 2.3, 2.6) })
    add("path", times.map { path(keys, $0) })
    add("clipFrame", times.map { clipFrame(swatClip.0, swatClip.1, $0) as Any })
    add("clipFrameEvery", times.map { clipFrame([0, 1, 0, 1, 2], every: 0.22, $0) as Any })
    add("hop", times.map { hop($0) })
    add("hop6", times.map { hop($0, height: 6) })
    add("punch", times.map { punch($0, 1, 0.12) })
    add("shake", times.map { shake($0, 1, 22) })
    // The video's captions as CoreText lays them out: each line's width, ascent and descent.
    add("captionLines", laidCaptions.map { $0.1.map { [$0.width, $0.ascent, $0.descent, $0.small] as [Any] } })
    let text = "{" + out.joined(separator: ",") + "}\n"
    FileManager.default.createFile(atPath: file, contents: text.data(using: .utf8))
}
