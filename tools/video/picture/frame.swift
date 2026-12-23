// Drawing one frame of a video: the desktop and the shot's world through its camera, then the vignette, the
// screen layers, the flash and the captions.

import CoreGraphics
import Foundation

let vignette = CGGradient(
    colorsSpace: CGColorSpace(name: CGColorSpace.sRGB),
    colors: [CGColor(gray: 0, alpha: 0), CGColor(gray: 0, alpha: 0.32)] as CFArray, locations: [0.5, 1])!

/// Water from beside the Dock, stretched under the bottom of the screenshot and darkened towards the edge.
/// It only shows behind TikTok's own buttons, when the cat sits high in the frame.
func drawWaterBelow(_ desktop: CGImage, screen: CGSize, depth: Double, ctx: CGContext) {
    guard let water = desktop.cropping(to: CGRect(x: 640, y: 1540, width: 500, height: 144)) else { return }
    drawImage(water, in: CGRect(x: 0, y: screen.height - 2, width: screen.width, height: depth + 4), ctx: ctx)
    let shade = CGGradient(
        colorsSpace: CGColorSpace(name: CGColorSpace.sRGB),
        colors: [CGColor(gray: 0, alpha: 0), CGColor(gray: 0, alpha: 0.7)] as CFArray, locations: [0, 1])!
    ctx.drawLinearGradient(
        shade, start: CGPoint(x: 0, y: screen.height), end: CGPoint(x: 0, y: screen.height + depth), options: [])
}

/// The parts of a shot's world, back to front, for a video that draws them one at a time.
enum WorldPart: CaseIterable {
    /// The desktop screenshot, and the water under it.
    case desktop
    /// The `.desktop` layers.
    case back
    /// The `.cats` layers and the main cat.
    case cats
    /// The `.front` and `.clicks` layers, and the cursor.
    case front
}

/// Where the shot's camera looks: video pixels per point, and the desktop point in the middle of the frame. It
/// stays inside the 9:16 crop of the desktop.
func cameraView(_ shot: Shot, t: Double, screen: CGSize) -> (scale: Double, centre: CGPoint) {
    let scale = width / screen.width * shot.camera.zoom
    let halfW = width / 2 / scale
    let halfH = height / 2 / scale
    let wobble = shot.shake / scale
    let cx = min(max(shot.camera.x + wobble * sin(t * 83), halfW), screen.width - halfW)
    let cameraY = shot.camera.middle ?? ground - (shot.camera.feet - height / 2) / scale
    let cy = min(max(cameraY + wobble * cos(t * 71), halfH), screen.height + shot.camera.below - halfH)
    return (scale, CGPoint(x: cx, y: cy))
}

/// Where a desktop point lands in the frame, in video pixels.
func onScreen(_ point: CGPoint, shot: Shot, t: Double, screen: CGSize) -> CGPoint {
    let view = cameraView(shot, t: t, screen: screen)
    return CGPoint(
        x: width / 2 + (point.x - view.centre.x) * view.scale, y: height / 2 + (point.y - view.centre.y) * view.scale)
}

/// Draws the parts of the shot's world, through its camera.
func drawWorld(
    _ shot: Shot, t: Double, desktop: CGImage, screen: CGSize, parts: Set<WorldPart> = Set(WorldPart.allCases),
    ctx: CGContext
) {
    func drawLayers(_ depth: Depth) {
        for layer in shot.layers where layer.depth == depth { layer.draw(in: shot, t: t, ctx: ctx) }
    }
    let view = cameraView(shot, t: t, screen: screen)
    ctx.saveGState()
    ctx.translateBy(x: width / 2, y: height / 2)
    ctx.scaleBy(x: view.scale, y: view.scale)
    ctx.translateBy(x: -view.centre.x, y: -view.centre.y)
    ctx.interpolationQuality = .high
    if parts.contains(.desktop) {
        let desktopSize = CGSize(
            width: Double(desktop.width) / pixelsPerPoint, height: Double(desktop.height) / pixelsPerPoint)
        if shot.camera.below > 0 { drawWaterBelow(desktop, screen: screen, depth: shot.camera.below, ctx: ctx) }
        drawImage(desktop, in: CGRect(origin: .zero, size: desktopSize), ctx: ctx)
    }
    if parts.contains(.back) { drawLayers(.desktop) }
    if parts.contains(.cats) {
        drawLayers(.cats)
        if !shot.catHidden {
            drawCat(
                coat: shot.coat, catX: shot.catX, pose: shot.pose, effectScale: shot.effectScale,
                mystery: shot.mystery, questionMark: shot.questionMark, t: t, ctx: ctx)
        }
    }
    if parts.contains(.front) {
        drawLayers(.front)
        drawLayers(.clicks)
        if let cursor = shot.cursor { drawCursor(at: cursor, press: shot.cursorPress, ctx: ctx) }
    }
    ctx.restoreGState()
}

/// Draws the whole of a shot but the captions, in video pixels with y going down.
func drawFrame(_ shot: Shot, t: Double, desktop: CGImage, screen: CGSize, ctx: CGContext) {
    ctx.setFillColor(CGColor(gray: 0, alpha: 1))
    ctx.fill(CGRect(x: 0, y: 0, width: width, height: height))
    drawWorld(shot, t: t, desktop: desktop, screen: screen, ctx: ctx)

    let full = CGRect(x: 0, y: 0, width: width, height: height)
    if shot.night > 0 {
        ctx.setFillColor(CGColor(srgbRed: 0.03, green: 0.05, blue: 0.2, alpha: shot.night))
        ctx.fill(full)
    }
    let centre = CGPoint(x: width / 2, y: height / 2)
    ctx.drawRadialGradient(
        vignette, startCenter: centre, startRadius: 0, endCenter: centre, endRadius: 1150,
        options: [.drawsAfterEndLocation])
    for layer in shot.layers where layer.depth == .screen { layer.draw(in: shot, t: t, ctx: ctx) }
    if shot.flash > 0 {
        ctx.setFillColor(CGColor(gray: 1, alpha: shot.flash))
        ctx.fill(full)
    }
}

/// Draws the video's frame at `t`, captions and all.
func render(_ t: Double, desktop: CGImage, screen: CGSize, ctx: CGContext) {
    ctx.saveGState()
    ctx.translateBy(x: 0, y: height)
    ctx.scaleBy(x: 1, y: -1)
    let shot = video.scene(t)
    if let look = shot.look {
        film(shot, look: look, t: t, desktop: desktop, screen: screen, ctx: ctx)
    } else {
        drawFrame(shot, t: t, desktop: desktop, screen: screen, ctx: ctx)
    }
    if let pixelCaptions {
        pixelCaptions.draw(t, ctx: ctx)
    } else if let caption = laidCaptions.last(where: { $0.0 <= t }) {
        // The first caption is there from frame 0, which TikTok uses as the cover by default.
        drawCaption(caption.1, age: caption.0 == 0 ? 1 : t - caption.0, ctx: ctx)
    }
    ctx.restoreGState()
}
