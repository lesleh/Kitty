// The install video, made 2026-12-03. The Critters icon is dragged into the Dock and launched, the cat
// bursts out and moves in, and on the drop the Settings window shows every coat.
//
// The cues are for the picture and the sound. The rest is built into one of them: the picture with
// -D PICTURE and the sound with -D SOUND. 2026-12-03-install.sh builds them, and renders the app's icon
// for the picture from Kitty/AppIcon.icon.

import Foundation
#if PICTURE
import AppKit
import CoreGraphics
import CoreText
#endif

/// When things happen in the install video.
enum InstallCue {
    /// The cursor is already dragging the icon on the first frame. The Dock opens a gap for it, and it
    /// drops in on the beat.
    static let gapOpens = 1.0
    static let drop = 2.0
    static let click = 2.5
    /// The launch bounces. The second lands as the cat bursts out.
    static let bounces = [3.0, 3.5]
    static let burst = 4.0
    static let watch = 4.5
    static let swats = [6.0, 6.5]
    static let settle = 7.0
    /// A full-screen video covers everything, and the cat hides until it closes.
    static let fullScreen = 8.0
    static let back = 10.0
    static let drowsy = 10.5
    static let yawn = 11.0
    static let asleep = 11.5
    /// The breakdown: the cursor creeps back and the cat wakes, then the cursor right-clicks it.
    static let wake = Music.breakdown
    static let rightClick = 13.5
    static let chooseSettings = 13.875
    /// The Settings window opens on the drop, and the cursor clicks each coat in turn, ending on the ginger.
    static let settings = Music.drop
    static let picks = [14.5, 15.0, 15.5, 16.0, 16.5]
    static let close = 16.75
    static let question = 18.0
    /// The cat dives back into its icon, and the cursor drags the icon out of the Dock, up to where the
    /// first frame's drag begins.
    static let dive = 19.0
    static let grab = 19.25
}

// MARK: - Picture

#if PICTURE

/// The Dock in desktop.webp, in screen points.
enum InstallDock {
    static let top = 755.0
    static let bottom = 836.5
    static let iconTop = 771.0
    static let iconSize = 50.0
    /// From one icon to the next.
    static let pitch = 66.0
    /// Everything right of this, the divider and the Trash, slides right to make room.
    static let cut = 202.0
    static let end = 305.0
    /// The new icon's left edge, in the gap after Messages.
    static let slot = 210.0
    /// The running app's dot under its icon.
    static let dotY = 830.75
    static let iconCentre = CGPoint(x: slot + iconSize / 2, y: iconTop + iconSize / 2)
}

/// The cat sits above its icon.
let installCatX = InstallDock.iconCentre.x - faceOffset.x

/// The whole Dock, with room above it for the drag, on the first frame and the loop back to it.
let installWide = Camera(x: 190, zoom: 1.25, feet: 1250, below: 150)
/// Close on the cat, high enough that the Dock shows above TikTok's caption.
let installClose = Camera(x: installCatX + faceOffset.x, zoom: 2.3, feet: 1350, below: 30)
/// The Settings window above the Dock, with the cat under it.
let installSettings = Camera(x: 206, zoom: 1.15, feet: 1350, below: 140)

func installBlend(_ a: Camera, _ b: Camera, _ u: Double) -> Camera {
    Camera(
        x: lerp(a.x, b.x, u), zoom: lerp(a.zoom, b.zoom, u), feet: lerp(a.feet, b.feet, u),
        below: lerp(a.below, b.below, u))
}

/// How far the gap after Messages is open, in points. It closes again once the icon is dragged out.
func installGap(_ t: Double) -> Double {
    let open = easeInOut(clamp01((t - InstallCue.gapOpens) / 0.5))
    let closed = easeInOut(clamp01((t - InstallCue.grab - 0.15) / 0.4))
    return InstallDock.pitch * (open - closed)
}

func installDocked(_ t: Double) -> Bool { t >= InstallCue.drop && t < InstallCue.grab }

/// Where the drag starts on the first frame, and where the loop brings the icon back to, under the caption.
let installDragStart = CGPoint(x: 308, y: 592)

/// Where the cursor holds the dragged icon: the tip sits a little right of and below its middle.
let installGrip = CGPoint(x: 8, y: 4)

/// The dragged icon's size and tilt: big and swinging at the top of the drag, Dock-sized at the bottom.
func installDragged(_ cursor: CGPoint, _ t: Double) -> (centre: CGPoint, size: Double, tilt: Double) {
    let u = clamp01((cursor.y - installDragStart.y) / (InstallDock.iconCentre.y + installGrip.y - installDragStart.y))
    let size = lerp(100, InstallDock.iconSize, easeOut(u))
    let scale = size / InstallDock.iconSize
    let centre = CGPoint(x: cursor.x - installGrip.x * scale, y: cursor.y - installGrip.y * scale)
    return (centre, size, -0.14 * (1 - u) + 0.03 * sin(t * 9) * (1 - u))
}

// The desktop's Dock, cut once into the strip that fills the gap and the part that slides.
let installStrip = desktop.cropping(
    to: CGRect(
        x: (InstallDock.cut - 4) * pixelsPerPoint, y: (InstallDock.top - 1) * pixelsPerPoint, width: 4 * pixelsPerPoint,
        height: (InstallDock.bottom - InstallDock.top + 2) * pixelsPerPoint))
let installSlider = desktop.cropping(
    to: CGRect(
        x: InstallDock.cut * pixelsPerPoint, y: (InstallDock.top - 1) * pixelsPerPoint,
        width: (InstallDock.end + 2 - InstallDock.cut) * pixelsPerPoint,
        height: (InstallDock.bottom - InstallDock.top + 2) * pixelsPerPoint))

/// The Dock with its gap opened `gap` points wide: the plain Dock between Messages and the divider is
/// stretched across the gap, and the divider and the Trash slide right.
func drawInstallDock(gap: Double, ctx: CGContext) {
    guard gap > 0.01, let strip = installStrip, let slider = installSlider else { return }
    let y = InstallDock.top - 1
    let h = InstallDock.bottom - InstallDock.top + 2
    ctx.saveGState()
    ctx.interpolationQuality = .high
    drawImage(strip, in: CGRect(x: InstallDock.cut, y: y, width: gap, height: h), ctx: ctx)
    drawImage(
        slider, in: CGRect(x: InstallDock.cut + gap, y: y, width: InstallDock.end + 2 - InstallDock.cut, height: h),
        ctx: ctx)
    ctx.restoreGState()
}

/// The Critters icon, `size` points square, standing on the middle of its bottom edge so it squashes
/// down onto the Dock.
func drawCrittersIcon(
    centre: CGPoint, size: Double, tilt: Double = 0, squash: Double = 0, lifted: Bool = false, ctx: CGContext
) {
    ctx.saveGState()
    ctx.translateBy(x: centre.x, y: centre.y + size / 2)
    ctx.rotate(by: tilt)
    ctx.scaleBy(x: 1 + squash, y: 1 - squash)
    if lifted { ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 18, color: CGColor(gray: 0, alpha: 0.35)) }
    ctx.interpolationQuality = .high
    drawImage(sprite("critters-icon"), in: CGRect(x: -size / 2, y: -size, width: size, height: size), ctx: ctx)
    ctx.restoreGState()
}

/// A line of text, for the label, the menu and the window.
func installLine(_ text: String, size: Double, weight: NSFont.Weight = .regular, colour: CGColor) -> (CTLine, Double) {
    let attributed = NSAttributedString(
        string: text,
        attributes: [
            .font: NSFont.systemFont(ofSize: size, weight: weight),
            NSAttributedString.Key(kCTForegroundColorAttributeName as String): colour,
        ])
    let line = CTLineCreateWithAttributedString(attributed)
    return (line, CTLineGetTypographicBounds(line, nil, nil, nil))
}

/// Draws a line with the left end of its baseline at `point`.
func drawInstallLine(_ line: CTLine, at point: CGPoint, ctx: CGContext) {
    ctx.saveGState()
    ctx.translateBy(x: point.x, y: point.y)
    ctx.scaleBy(x: 1, y: -1)
    ctx.textPosition = .zero
    CTLineDraw(line, ctx)
    ctx.restoreGState()
}

/// The Dock's name label over an icon: white text on a dark rounded box.
func drawDockLabel(_ text: String, over centre: CGPoint, alpha: Double, ctx: CGContext) {
    guard alpha > 0 else { return }
    let (line, textWidth) = installLine(text, size: 11, weight: .medium, colour: CGColor(gray: 1, alpha: 1))
    let box = CGRect(x: centre.x - textWidth / 2 - 9, y: InstallDock.iconTop - 30, width: textWidth + 18, height: 21)
    ctx.saveGState()
    ctx.setAlpha(alpha)
    ctx.setFillColor(CGColor(gray: 0.12, alpha: 0.82))
    ctx.addPath(CGPath(roundedRect: box, cornerWidth: 7, cornerHeight: 7, transform: nil))
    ctx.fillPath()
    drawInstallLine(line, at: CGPoint(x: box.minX + 9, y: box.maxY - 6.5), ctx: ctx)
    ctx.restoreGState()
}

/// The icon's height above the Dock during the launch bounces.
func installBounce(_ t: Double) -> Double {
    for start in InstallCue.bounces where t >= start && t < start + 0.5 {
        return 22 * sin(.pi * (t - start) / 0.5)
    }
    return 0
}

/// The squash as the icon lands: on the drop, after each bounce, and as the cat dives back in.
func installSquash(_ t: Double) -> Double {
    let landings = [InstallCue.drop] + InstallCue.bounces.map { $0 + 0.5 } + [InstallCue.dive + 0.15]
    guard let landed = landings.last(where: { $0 <= t }) else { return 0 }
    let age = t - landed
    return 0.14 * exp(-age * 12) * cos(age * 30)
}

/// Everything the video adds to the desktop behind the cat: the gap in the Dock, the icon sitting in it,
/// its running dot and its name.
func installDesktop(_ t: Double) -> (CGContext) -> Void {
    { ctx in
        drawInstallDock(gap: installGap(t), ctx: ctx)
        guard installDocked(t) else { return }
        let lift = installBounce(t)
        drawCrittersIcon(
            centre: CGPoint(x: InstallDock.iconCentre.x, y: InstallDock.iconCentre.y - lift),
            size: InstallDock.iconSize,
            squash: installSquash(t), ctx: ctx)
        if t >= InstallCue.bounces[0] {
            ctx.setFillColor(CGColor(gray: 0.08, alpha: 0.9))
            ctx.fillEllipse(
                in: CGRect(x: InstallDock.iconCentre.x - 1.6, y: InstallDock.dotY - 1.6, width: 3.2, height: 3.2))
        }
        let label = min(clamp01((t - InstallCue.click) / 0.08), clamp01((InstallCue.burst + 0.1 - t) / 0.1))
        drawDockLabel("Critters", over: CGPoint(x: InstallDock.iconCentre.x, y: 0), alpha: label, ctx: ctx)
    }
}

// MARK: Full-screen video

/// A full-screen video over the whole desktop: a sunset on the sea, with the player's controls. It
/// grows from the middle of the shot as it opens, and shrinks away as it closes.
func drawFullScreenVideo(_ t: Double, ctx: CGContext) {
    let opening = easeOut(clamp01((t - InstallCue.fullScreen) / 0.22))
    let closing = easeIn(clamp01((t - InstallCue.back) / 0.2))
    let scale = lerp(0.15, 1, opening) * lerp(1, 0.15, closing)
    guard t >= InstallCue.fullScreen, closing < 1 else { return }
    let middle = CGPoint(x: installClose.x, y: 680)
    ctx.saveGState()
    ctx.setAlpha(1 - closing)
    ctx.translateBy(x: middle.x, y: middle.y)
    ctx.scaleBy(x: scale, y: scale)
    ctx.translateBy(x: -middle.x, y: -middle.y)
    let screenRect = CGRect(x: -40, y: -40, width: 560, height: 960)
    ctx.clip(to: screenRect)
    let sky = CGGradient(
        colorsSpace: CGColorSpace(name: CGColorSpace.sRGB),
        colors: [
            CGColor(srgbRed: 0.16, green: 0.12, blue: 0.36, alpha: 1),
            CGColor(srgbRed: 0.85, green: 0.36, blue: 0.42, alpha: 1),
            CGColor(srgbRed: 0.99, green: 0.66, blue: 0.36, alpha: 1),
        ] as CFArray, locations: [0, 0.65, 1])!
    ctx.drawLinearGradient(
        sky, start: CGPoint(x: 0, y: 420), end: CGPoint(x: 0, y: 700), options: [.drawsBeforeStartLocation])
    // The sun sinks as the video plays.
    let sunY = 640 + 10 * (t - InstallCue.fullScreen)
    ctx.setFillColor(CGColor(srgbRed: 1, green: 0.86, blue: 0.55, alpha: 1))
    ctx.fillEllipse(in: CGRect(x: 250, y: sunY - 34, width: 68, height: 68))
    ctx.setFillColor(CGColor(srgbRed: 0.12, green: 0.14, blue: 0.32, alpha: 1))
    ctx.fill(CGRect(x: -40, y: 700, width: 560, height: 260))
    ctx.setFillColor(CGColor(srgbRed: 1, green: 0.78, blue: 0.5, alpha: 0.7))
    for (i, w) in [44.0, 30, 20, 12].enumerated() {
        let shimmer = 4 * sin(t * 6 + Double(i))
        ctx.fill(CGRect(x: 284 - w / 2 + shimmer, y: 708 + Double(i) * 9, width: w, height: 3))
    }
    // The player's controls: play, pause and a progress bar creeping along.
    let bar = CGRect(x: 152, y: 742, width: 166, height: 30)
    ctx.setFillColor(CGColor(gray: 0.1, alpha: 0.6))
    ctx.addPath(CGPath(roundedRect: bar, cornerWidth: 15, cornerHeight: 15, transform: nil))
    ctx.fillPath()
    ctx.setFillColor(CGColor(gray: 1, alpha: 0.9))
    ctx.fill(CGRect(x: bar.minX + 13, y: bar.minY + 9, width: 3.5, height: 12))
    ctx.fill(CGRect(x: bar.minX + 20, y: bar.minY + 9, width: 3.5, height: 12))
    let track = CGRect(x: bar.minX + 34, y: bar.midY - 1.5, width: bar.width - 48, height: 3)
    ctx.setFillColor(CGColor(gray: 1, alpha: 0.3))
    ctx.fill(track)
    ctx.setFillColor(CGColor(gray: 1, alpha: 0.95))
    ctx.fill(
        CGRect(x: track.minX, y: track.minY, width: track.width * (0.3 + 0.08 * (t - InstallCue.fullScreen)), height: 3)
    )
    ctx.restoreGState()
}

// MARK: The cat's menu

let installMenuItems = ["Give yarn", "Settings…", "Quit Critters"]
let installMenuWidth = 104.0
let installMenuRow = 20.0

/// The cat's right-click menu, its top-left corner at the click, with the item under the cursor
/// highlighted.
func drawInstallMenu(at corner: CGPoint, highlighted: Int?, alpha: Double, ctx: CGContext) {
    let height = 5 + installMenuRow * 3 + 9 + 5
    let box = CGRect(x: corner.x, y: corner.y, width: installMenuWidth, height: height)
    ctx.saveGState()
    ctx.setAlpha(alpha)
    ctx.setShadow(offset: CGSize(width: 0, height: -6), blur: 16, color: CGColor(gray: 0, alpha: 0.35))
    ctx.setFillColor(CGColor(gray: 0.97, alpha: 0.96))
    ctx.addPath(CGPath(roundedRect: box, cornerWidth: 9, cornerHeight: 9, transform: nil))
    ctx.fillPath()
    ctx.setShadow(offset: .zero, blur: 0, color: nil)
    var y = box.minY + 5
    for (i, item) in installMenuItems.enumerated() {
        if i == 2 {
            ctx.setFillColor(CGColor(gray: 0, alpha: 0.12))
            ctx.fill(CGRect(x: box.minX + 10, y: y + 4, width: installMenuWidth - 20, height: 1))
            y += 9
        }
        let selected = i == highlighted
        if selected {
            ctx.setFillColor(CGColor(srgbRed: 0.04, green: 0.45, blue: 0.98, alpha: 1))
            let row = CGRect(x: box.minX + 5, y: y, width: installMenuWidth - 10, height: installMenuRow)
            ctx.addPath(CGPath(roundedRect: row, cornerWidth: 5, cornerHeight: 5, transform: nil))
            ctx.fillPath()
        }
        let (line, _) = installLine(item, size: 12.5, colour: CGColor(gray: selected ? 1 : 0.1, alpha: 1))
        drawInstallLine(line, at: CGPoint(x: box.minX + 14, y: y + 14.5), ctx: ctx)
        y += installMenuRow
    }
    ctx.restoreGState()
}

/// Where the cursor right-clicks the cat, and where it points at Settings… in the menu.
let installRightClick = CGPoint(x: 250, y: 700)
let installSettingsItem = CGPoint(x: 284, y: 700 + 5 + installMenuRow * 1.5)

// MARK: The Settings window

/// The coats in the app's Settings window, in the app's order, 2 to a row.
let installChoices: [(Coat, String)] = [
    (.ginger, "Ginger cat"), (.calico, "Calico cat"), (.black, "Black cat"), (.brownTabby, "Brown tabby cat"),
    (.sphynx, "Sphynx cat"),
]
/// The coat the cursor clicks at each pick: each of the others in turn, then back to the ginger.
let installPickOrder = [1, 2, 3, 4, 0]

enum InstallWindow {
    static let frame = CGRect(x: 81, y: 318, width: 250, height: 298)
    static let titleBar = 26.0
    static let box = CGRect(x: frame.minX + 12, y: frame.minY + titleBar + 20, width: frame.width - 24, height: 242)
    static let cell = CGSize(width: 98, height: 70)
    static let gap = 8.0
    /// Points per sprite pixel in the portraits.
    static let portrait = 1.5

    static func cellRect(_ index: Int) -> CGRect {
        let column = Double(index % 2)
        let row = Double(index / 2)
        return CGRect(
            x: box.minX + 10 + column * (cell.width + 10), y: box.minY + 8 + row * (cell.height + gap),
            width: cell.width,
            height: cell.height)
    }
}

/// Which choice is ticked at `t`: the last one clicked.
func installChosen(_ t: Double) -> Int {
    guard let index = InstallCue.picks.lastIndex(where: { $0 <= t }) else { return 0 }
    return installPickOrder[index]
}

/// The Settings window, as the app draws it: a grouped form with each pet's portrait and name, the chosen
/// one outlined.
func drawInstallSettings(_ t: Double, ctx: CGContext) {
    let opening = clamp01((t - InstallCue.settings) / 0.25)
    let closing = clamp01((t - InstallCue.close) / 0.15)
    guard t >= InstallCue.settings, closing < 1 else { return }
    let frame = InstallWindow.frame
    let scale = lerp(0.6, 1, easeOutBack(opening)) * lerp(1, 0.85, closing)
    ctx.saveGState()
    ctx.setAlpha(clamp01(opening * 5) * (1 - closing))
    ctx.translateBy(x: frame.midX, y: frame.midY)
    ctx.scaleBy(x: scale, y: scale)
    ctx.translateBy(x: -frame.midX, y: -frame.midY)

    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -14), blur: 34, color: CGColor(gray: 0, alpha: 0.4))
    ctx.setFillColor(CGColor(gray: 0.93, alpha: 1))
    ctx.addPath(CGPath(roundedRect: frame, cornerWidth: 14, cornerHeight: 14, transform: nil))
    ctx.fillPath()
    ctx.restoreGState()

    // Title bar: close button only, as the app's window has, and the title.
    let lights = [
        CGColor(srgbRed: 1, green: 0.37, blue: 0.34, alpha: 1), CGColor(gray: 0.8, alpha: 1),
        CGColor(gray: 0.8, alpha: 1),
    ]
    for (i, colour) in lights.enumerated() {
        ctx.setFillColor(colour)
        ctx.fillEllipse(in: CGRect(x: frame.minX + 12 + Double(i) * 17, y: frame.minY + 8, width: 11, height: 11))
    }
    let (title, titleWidth) = installLine(
        "Critters Settings", size: 11, weight: .semibold, colour: CGColor(gray: 0.15, alpha: 1))
    drawInstallLine(title, at: CGPoint(x: frame.midX - titleWidth / 2, y: frame.minY + 17.5), ctx: ctx)

    let box = InstallWindow.box
    let (header, _) = installLine("Pet", size: 10.5, weight: .semibold, colour: CGColor(gray: 0.45, alpha: 1))
    drawInstallLine(header, at: CGPoint(x: box.minX + 8, y: box.minY - 6), ctx: ctx)
    ctx.setFillColor(CGColor(gray: 1, alpha: 1))
    ctx.addPath(CGPath(roundedRect: box, cornerWidth: 10, cornerHeight: 10, transform: nil))
    ctx.fillPath()

    let blue = CGColor(srgbRed: 0.04, green: 0.45, blue: 0.98, alpha: 1)
    let chosen = installChosen(t)
    for (index, (coat, name)) in installChoices.enumerated() {
        let cell = InstallWindow.cellRect(index)
        let outline = CGPath(roundedRect: cell, cornerWidth: 8, cornerHeight: 8, transform: nil)
        if index == chosen {
            ctx.setFillColor(blue.copy(alpha: 0.15)!)
            ctx.addPath(outline)
            ctx.fillPath()
        }
        ctx.setStrokeColor(index == chosen ? blue : CGColor(gray: 0.5, alpha: 0.3))
        ctx.setLineWidth(index == chosen ? 1.6 : 0.8)
        ctx.addPath(outline)
        ctx.strokePath()

        let p = InstallWindow.portrait
        let left = cell.midX - 16 * p
        let top = cell.minY + 3
        ctx.interpolationQuality = .none
        for (image, x, y) in [
            ("cat-\(coat.rawValue)-sit-0", 0.0, 0.0), (coat.face("eyes-open-middle-middle"), 9, 10),
            (coat.face("eyes-open-middle-middle"), 18, 10),
        ] {
            let picture = sprite(image)
            drawImage(
                picture,
                in: CGRect(
                    x: left + x * p, y: top + y * p, width: Double(picture.width) * p,
                    height: Double(picture.height) * p),
                ctx: ctx)
        }
        let (label, labelWidth) = installLine(name, size: 9.5, colour: CGColor(gray: 0.12, alpha: 1))
        drawInstallLine(label, at: CGPoint(x: cell.midX - labelWidth / 2, y: cell.maxY - 6), ctx: ctx)
    }
    ctx.restoreGState()
}

/// The middle of a choice's portrait, where the cursor clicks it.
func installChoicePoint(_ index: Int) -> CGPoint {
    let cell = InstallWindow.cellRect(index)
    return CGPoint(x: cell.midX + 4, y: cell.minY + 30)
}

// MARK: Scenes

/// 0 to 4 s. The cursor drags the icon down into the gap, drops it on the beat, clicks it, and it bounces.
func installArrival(_ t: Double) -> Shot {
    var shot = Shot()
    shot.catHidden = true
    shot.behind = installDesktop(t)
    let docked = CGPoint(x: InstallDock.iconCentre.x + installGrip.x, y: InstallDock.iconCentre.y + installGrip.y)
    let cursor = path(
        [
            Key(0, installDragStart.x, installDragStart.y), Key(1.2, 250, 742), Key(1.75, docked.x, docked.y, easeOut),
            Key(InstallCue.drop, docked.x, docked.y),
            Key(2.35, docked.x + 2, docked.y - 4, easeOut),
        ], t)
    shot.cursor = cursor
    if t < InstallCue.drop {
        let held = installDragged(cursor, t)
        shot.inFront = { ctx in
            drawCrittersIcon(centre: held.centre, size: held.size, tilt: held.tilt, lifted: true, ctx: ctx)
        }
        shot.cursorPress = 1
    }
    clicks([InstallCue.click], at: cursor, t, into: &shot)
    if t < InstallCue.drop {
        shot.camera = installWide
        shot.camera.zoom += ramp(t, 0, InstallCue.drop, 0, 0.06, { $0 }) + punch(t, 0, 0.08)
    } else {
        let closer = Camera(x: InstallDock.iconCentre.x, zoom: 2.0, feet: 1300, below: 60)
        shot.camera = installBlend(installWide, closer, easeInOut(clamp01((t - InstallCue.drop) / 1.9)))
        shot.camera.zoom += 0.06 * (1 - clamp01((t - InstallCue.drop) / 0.5)) + punch(t, InstallCue.drop, 0.06)
        for bounce in InstallCue.bounces { shot.camera.zoom += punch(t, bounce, 0.04) }
    }
    shot.shake = shake(t, 0, 14) + shake(t, InstallCue.drop, 10)
    return shot
}

/// The tail swishing from `start`, as the app's sitting cat flicks it.
func installSwish(_ t: Double, from start: Double) -> Int {
    clipFrame(swish, every: 0.18, t - start) ?? 0
}

/// 4 to 8 s. The cat bursts out of its icon, watches the cursor sweep past, swats it twice and settles.
func installMovesIn(_ t: Double) -> Shot {
    var shot = Shot()
    shot.catX = installCatX
    shot.behind = installDesktop(t)
    let since = t - InstallCue.burst
    shot.cursor = path(
        [
            Key(InstallCue.burst, InstallDock.iconCentre.x + 10, 800), Key(4.4, 400, 600, easeOut), Key(5.2, 110, 612),
            Key(5.85, 300, 668), Key(6.12, 336, 640, easeOut), Key(6.42, 300, 668), Key(6.85, 440, 540, easeOut),
            Key(InstallCue.fullScreen, 420, 560),
        ], t)
    shot.pose.eyes = eyes(lookingAt: shot.cursor, catX: installCatX)
    if since < 0.5 {
        shot.pose = Pose(eyes: .named("happy"), mouth: "open", lift: hop(since, height: 8))
        shot.confetti = [Burst(at: CGPoint(x: InstallDock.iconCentre.x, y: InstallDock.iconTop), age: since, seed: 4)]
        shot.dust = [Burst(at: CGPoint(x: InstallDock.iconCentre.x, y: ground), age: since, seed: 5)]
    }
    if let frame = clipFrame(swatClip.0, swatClip.1, t - InstallCue.swats[1] + swatHitsAfter)
        ?? clipFrame(swatClip.0, swatClip.1, t - InstallCue.swats[0] + swatHitsAfter)
    {
        shot.pose = Pose(animation: "swat-right", frame: frame)
    }
    if t >= InstallCue.settle {
        shot.pose.frame = installSwish(t, from: InstallCue.settle)
        if t >= 7.5 && t < 7.62 { shot.pose.eyes = .named("closed") }
    }
    shot.camera = installClose
    shot.camera.zoom =
        ramp(t, InstallCue.burst, InstallCue.fullScreen, 2.3, 2.5, { $0 }) + punch(t, InstallCue.burst, 0.15)
    for swat in InstallCue.swats { shot.camera.zoom += punch(t, swat, 0.1) }
    shot.flash = 0.55 * exp(-since * 10)
    shot.shake = shake(t, InstallCue.burst, 24) + shake(t, InstallCue.swats[0], 18) + shake(t, InstallCue.swats[1], 22)
    return shot
}

/// 8 to 10 s. A full-screen video covers everything, and the cat is out of the way until it closes.
func installHides(_ t: Double) -> Shot {
    var shot = Shot()
    shot.catX = installCatX
    shot.behind = installDesktop(t)
    shot.catHidden = t >= InstallCue.fullScreen + 0.12
    shot.inFront = { ctx in drawFullScreenVideo(t, ctx: ctx) }
    shot.camera = installClose
    shot.camera.zoom = 2.5
    return shot
}

/// 10 to 14 s. The cat pops back, gets drowsy and sleeps. In the breakdown the cursor creeps back, the
/// cat wakes with a yawn and a stretch, and the cursor right-clicks it and picks Settings… from its menu.
func installNaps(_ t: Double) -> Shot {
    var shot = Shot()
    shot.catX = installCatX
    shot.behind = installDesktop(t)
    switch t {
    case ..<InstallCue.drowsy:
        shot.pose = Pose(eyes: .gaze(0, 0), lift: hop(t - InstallCue.back, height: 5))
    case ..<InstallCue.yawn:
        shot.pose = Pose(eyes: t < 10.8 ? .named("closed") : .gaze(0, 1))
    case ..<InstallCue.asleep, InstallCue.wake..<13.25:
        shot.pose = Pose(eyes: .named("closed"), mouth: "yawn")
    case ..<InstallCue.wake:
        let breath = Int(max(0, t - InstallCue.asleep) / 0.5) % 2
        shot.pose = Pose(animation: "sleep", frame: breath, effects: ["sleep"], effectsRise: breath)
    case ..<InstallCue.rightClick:
        shot.pose = Pose(animation: "stretch")
    default:
        break
    }
    if t >= 12.75 {
        shot.cursor = path(
            [
                Key(12.75, 430, 600), Key(13.3, 330, 660, easeOut),
                Key(InstallCue.rightClick, installRightClick.x, installRightClick.y),
                Key(13.75, installSettingsItem.x, installSettingsItem.y, easeOut),
            ], t)
        if t >= InstallCue.rightClick { shot.pose.eyes = eyes(lookingAt: shot.cursor, catX: installCatX) }
        clicks([InstallCue.rightClick, InstallCue.chooseSettings], at: shot.cursor!, t, into: &shot)
    }
    if t >= InstallCue.rightClick && t < InstallCue.chooseSettings + 0.08 {
        let appear = clamp01((t - InstallCue.rightClick) / 0.08)
        let highlighted = t >= 13.72 ? 1 : nil
        shot.inFront = { ctx in
            drawInstallMenu(at: installRightClick, highlighted: highlighted, alpha: appear, ctx: ctx)
        }
    }
    if t < InstallCue.back + 0.2 { shot.inFront = { ctx in drawFullScreenVideo(t, ctx: ctx) } }
    shot.camera = installClose
    shot.camera.x = ramp(t, InstallCue.wake, InstallCue.rightClick, installClose.x, 260)
    shot.camera.zoom =
        t < InstallCue.wake
        ? ramp(t, InstallCue.back, InstallCue.wake, 2.5, 2.7)
        : ramp(t, InstallCue.wake, InstallCue.rightClick, 2.7, 2.2)
    shot.camera.zoom += punch(t, InstallCue.back, 0.08)
    return shot
}

/// 14 to 18 s. The Settings window bursts open on the drop. The cursor clicks each coat in turn and the
/// cat below changes with a pop, back to the ginger, and the window closes.
func installPicks(_ t: Double) -> Shot {
    var shot = Shot()
    shot.catX = installCatX
    shot.behind = installDesktop(t)
    shot.coat = installChoices[installChosen(t)].0
    var keys = [Key(InstallCue.settings, installSettingsItem.x, installSettingsItem.y)]
    for (pick, index) in zip(InstallCue.picks, installPickOrder) {
        let point = installChoicePoint(index)
        keys += [Key(pick - 0.14, point.x, point.y, easeOut), Key(pick + 0.08, point.x, point.y)]
    }
    keys.append(Key(17.2, 330, 620, easeInOut))
    shot.cursor = path(keys, t)
    clicks(InstallCue.picks, at: shot.cursor!, t, into: &shot)
    let pick = InstallCue.picks.last(where: { $0 <= t })
    shot.pose = Pose(
        eyes: eyes(lookingAt: shot.cursor, catX: installCatX),
        mouth: pick.map { t - $0 < 0.15 ? "open" : nil } ?? nil, lift: pick.map { hop(t - $0, height: 3) } ?? 0)
    if let pick, t - pick < 0.12 { shot.pose.eyes = .named("happy") }
    shot.inFront = { ctx in drawInstallSettings(t, ctx: ctx) }
    let back = easeInOut(clamp01((t - InstallCue.close) / 0.5))
    shot.camera = installBlend(installSettings, installClose, back)
    shot.camera.zoom += punch(t, InstallCue.settings, 0.08)
    shot.flash = 0.5 * exp(-(t - InstallCue.settings) * 10)
    if let pick { shot.flash = max(shot.flash, 0.18 * exp(-(t - pick) * 20)) }
    shot.shake = shake(t, InstallCue.settings, 18)
    return shot
}

/// 18 to 20 s. The question, then the cat dives back into its icon and the cursor drags the icon out of
/// the Dock and up, to where the first frame's drag begins.
func installOutro(_ t: Double) -> Shot {
    var shot = Shot()
    shot.catX = installCatX
    shot.behind = installDesktop(t)
    let docked = CGPoint(x: InstallDock.iconCentre.x + installGrip.x, y: InstallDock.iconCentre.y + installGrip.y)
    let cursor = path(
        [
            Key(InstallCue.dive, 330, 620), Key(InstallCue.grab, docked.x, docked.y, easeOut),
            Key(duration, installDragStart.x, installDragStart.y, easeOut),
        ], t)
    shot.cursor = cursor
    shot.pose = Pose(eyes: eyes(lookingAt: cursor, catX: installCatX), lift: hop(t - InstallCue.dive, height: 6))
    shot.pose.frame = installSwish(t, from: 18.3)
    if t >= 18.6 && t < 18.72 { shot.pose.eyes = .named("closed") }
    shot.catHidden = t >= InstallCue.dive + 0.15
    if t >= InstallCue.dive + 0.15 {
        shot.dust = [
            Burst(at: CGPoint(x: InstallDock.iconCentre.x, y: ground), age: t - InstallCue.dive - 0.15, seed: 7)
        ]
    }
    clicks([InstallCue.grab], at: cursor, t, into: &shot)
    if t >= InstallCue.grab {
        let held = installDragged(cursor, t)
        shot.inFront = { ctx in
            drawCrittersIcon(centre: held.centre, size: held.size, tilt: held.tilt, lifted: true, ctx: ctx)
        }
        shot.cursorPress = 1
    }
    shot.camera = installBlend(
        installClose, installWide, easeInOut(clamp01((t - InstallCue.dive) / (duration - InstallCue.dive))))
    return shot
}

func installScene(_ t: Double) -> Shot {
    switch t {
    case ..<InstallCue.burst: installArrival(t)
    case ..<InstallCue.fullScreen: installMovesIn(t)
    case ..<InstallCue.back: installHides(t)
    case ..<InstallCue.settings: installNaps(t)
    case ..<InstallCue.question: installPicks(t)
    default: installOutro(t)
    }
}

/// On-screen text, each shown until the next one. *Stars* mark words in the accent colour. An empty
/// caption clears the screen for the menu and the Settings window.
let installCaptions: [(Double, String)] = [
    (0.0, "I made a cat that\nlives on *your* Mac"),
    (InstallCue.burst, "it *moves in*"),
    (InstallCue.watch, "it watches\nyour *cursor*"),
    (InstallCue.swats[0], "and *swats* it"),
    (InstallCue.fullScreen, "it *hides* for\nyour videos"),
    (InstallCue.drowsy, "and *naps*\nwhen you leave"),
    (InstallCue.wake, ""),
    (InstallCue.question, "which one would\nyou *pick*?"),
]

/// The captions in the pixel look, knocked by the drop, the bounces, the swats and the Settings window.
/// "it moves in" lands with an impact frame as the cat bursts out.
let installPixelCaptions = PixelCaptions(
    installCaptions,
    hits: ([InstallCue.drop] + InstallCue.bounces + InstallCue.swats).map { ($0, false) } + [
        (InstallCue.burst, true), (InstallCue.settings, true),
    ],
    impacts: [InstallCue.burst])

#endif

// MARK: - Sound

#if SOUND

extension Effects {
    /// A low thud, for the icon landing and the cat bursting out.
    func installThud(_ at: Double, gain: Double = 0.7) {
        track.add(at: at, length: 0.3, gain: gain, glide(from: 150, to: 45, over: 0.25) >>> { $0 * exp(-$1 * 12) })
    }

    /// The install video's sound effects.
    func install() {
        // The drag: a hit on the first frame, then a whoosh on each half-beat down to the Dock.
        installThud(0, gain: 0.6)
        whoosh(0, length: 0.35, gain: 0.35)
        for at in [0.5, 1.0, 1.5] { whoosh(at - 0.05, length: 0.18, gain: 0.25) }
        tick(InstallCue.gapOpens, gain: 0.2)
        installThud(InstallCue.drop)
        tick(InstallCue.drop, gain: 0.3)
        click(InstallCue.click)
        // The launch bounces: a springy rise for each.
        for at in InstallCue.bounces {
            track.add(at: at, length: 0.25, gain: 0.3, glide(from: 260, to: 620, over: 0.2) >>> { $0 * exp(-$1 * 9) })
        }
        // The cat bursts out.
        whoosh(InstallCue.burst - 0.12, length: 0.25, gain: 0.35)
        pop(InstallCue.burst, 0.9)
        installThud(InstallCue.burst, gain: 0.9)
        sparkle(InstallCue.burst + 0.08)
        for swat in InstallCue.swats { swipe(swat) }
        // The full-screen video: in with a whoosh, the film's sound muffled underneath, and out with a pop.
        whoosh(InstallCue.fullScreen - 0.05, length: 0.3, gain: 0.4)
        var noise = Noise(state: seed)
        var filter = LowPass()
        let film = InstallCue.back - InstallCue.fullScreen
        track.add(at: InstallCue.fullScreen + 0.1, length: film - 0.1, gain: 0.25) { u in
            filter(noise.next(), cutoff: 380) * (0.6 + 0.4 * sin(2 * .pi * 1.3 * u)) * min(1, u * 6)
                * min(1, (film - 0.1 - u) * 8)
        }
        pop(InstallCue.back)
        sigh(InstallCue.yawn)
        sigh(InstallCue.wake + 0.05)
        click(InstallCue.rightClick)
        click(InstallCue.chooseSettings)
        // The Settings window on the drop.
        whoosh(Music.drop - 0.1, length: 0.3, gain: 0.4)
        pop(Music.drop, 0.8)
        installThud(Music.drop, gain: 0.8)
        // Each coat: a click and a pop, a step higher each time.
        for (i, pick) in InstallCue.picks.enumerated() {
            click(pick)
            pop(pick, 1 + 0.12 * Double(i))
        }
        whoosh(InstallCue.close - 0.05, length: 0.22, gain: 0.3)
        sparkle(InstallCue.question)
        // The dive back into the icon, the grab, and the drag up into the loop.
        pop(InstallCue.dive + 0.15, 0.7)
        click(InstallCue.grab)
        whoosh(InstallCue.grab + 0.1, length: duration - InstallCue.grab - 0.1, gain: 0.3)
    }
}

#endif
