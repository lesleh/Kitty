// Sizes and places every video shares: the frame, the desktop's scale and the Dock, and the accent colours.

import CoreGraphics
import Foundation

let videoWidth = 1080
let videoHeight = 1920
/// Frames a second. Scenes work in seconds, so they draw the same at any rate.
let fps = ProcessInfo.processInfo.environment["FPS"].flatMap(Double.init) ?? 30

// The desktop is laid out in screen points. The screenshot is a Retina capture: 2 pixels to a point.
// The Dock positions below are measured from desktop.webp, the screenshot every video uses.
let pixelsPerPoint = 2.0
/// Points per sprite pixel, as in the app.
let spritePixel = 4.0
/// The top edge of the Dock. The cat sits on it.
let ground = 755.0
/// Left edge of the cat's frame when it sits at home, above the Trash.
let home = 180.0
/// The middle of the cat's face when it sits at home.
let faceOffset = CGPoint(x: 64, y: -76)

let accent = CGColor(srgbRed: 0.96, green: 0.42, blue: 0.0, alpha: 1)
let ink = CGColor(srgbRed: 0.07, green: 0.07, blue: 0.08, alpha: 1)

let width = Double(videoWidth)
let height = Double(videoHeight)
