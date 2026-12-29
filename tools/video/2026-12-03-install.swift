// The install video, made 2026-12-03. The cat bursts out of the Critters icon in the Dock on the first
// frame and shows what it does, and on the drop the Settings window shows every coat. It ends on a click
// on the icon, which leads back into the burst.
//
// The cues are for the picture and the sound. The rest is built into one of them: the picture with
// -D PICTURE and the sound with -D SOUND. 2026-12-03-install.sh builds them, and renders the app's icon
// for the picture from the icon as it was then, old-cats/AppIcon.icon.

import Foundation

#if PICTURE
import AppKit
import CoreGraphics
import CoreText
#endif

/// The cat bursts out of the Critters icon in the Dock and shows what it does, and the Settings window
/// shows every coat on the drop.
struct InstallVideo: Video {
    let name = "install"
    #if PICTURE
    func scene(_ t: Double) -> Shot { installScene(t) }
    var captions: [(Double, String)] { installCaptions }
    var pixelCaptions: PixelCaptions? { installPixelCaptions }
    #endif
    #if SOUND
    func addEffects(to effects: Effects) { effects.install() }
    #endif
}

/// When things happen in the install video.
enum InstallCue {
    /// The cat is already bursting out of its icon on the first frame, this far into the burst: at the top
    /// of its leap, ringed by confetti, as TikTok's default cover.
    static let burstAge = 0.25
    static let swats = [1.0, 1.5]
    /// The cursor picks the cat up, carries it and sets it down again on its spot.
    static let pickUp = 2.0
    static let putDown = 3.5
    /// Zoomies along the Dock: out to the right, back past home to the left, then home.
    static let zoomies = 4.0
    static let turns = [4.6, 5.3]
    static let home = 5.6
    /// The cursor parks on Messages. The cat locks on, wiggles its bottom and pounces, then walks home.
    static let lockOn = 6.0
    static let wiggle = 6.5
    static let leap = 7.5
    static let landing = 8.0
    static let walkBack = 9.0
    static let knead = 9.5
    static let yawn = 10.5
    static let asleep = 11.0
    /// The breakdown: the cursor creeps back and the cat wakes, then the cursor right-clicks it.
    static let wake = Music.breakdown
    static let rightClick = 13.5
    static let chooseSettings = 13.875
    /// The Settings window opens on the drop, and the cursor clicks each coat in turn, ending on the ginger.
    static let settings = Music.drop
    /// The camera dives from the window to the cat, which changes coat big on each pick.
    static let closeUp = 14.3
    static let picks = [14.5, 15.0, 15.5, 16.0, 16.5]
    static let close = 16.75
    static let question = 18.0
    /// The cat dives back into its icon, and the cursor clicks the icon. It bounces once, and the cat
    /// bursts out of it on the first frame.
    static let dive = 19.0
    static let hover = 19.35
    static let click = 19.5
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

/// Close on the cat, high enough that the Dock shows above TikTok's caption.
let installClose = Camera(x: installCatX + faceOffset.x, zoom: 2.3, feet: 1350, below: 30)
/// The Settings window above the Dock, with the cat under it.
let installSettings = Camera(x: 206, zoom: 1.15, feet: 1350, below: 140)

func installBlend(_ a: Camera, _ b: Camera, _ u: Double) -> Camera {
    Camera(
        x: lerp(a.x, b.x, u), zoom: lerp(a.zoom, b.zoom, u), feet: lerp(a.feet, b.feet, u),
        below: lerp(a.below, b.below, u))
}

/// Where the cursor points at the icon: a little right of and below its middle.
let installOnIcon = CGPoint(x: InstallDock.iconCentre.x + 8, y: InstallDock.iconCentre.y + 4)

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

/// The Dock with a gap one icon wide after Messages: the plain Dock between Messages and the divider is
/// stretched across the gap, and the divider and the Trash sit to the right of it.
func drawInstallDock(ctx: CGContext) {
    let gap = InstallDock.pitch
    guard let strip = installStrip, let slider = installSlider else { return }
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
func drawCrittersIcon(centre: CGPoint, size: Double, squash: Double = 0, ctx: CGContext) {
    ctx.saveGState()
    ctx.translateBy(x: centre.x, y: centre.y + size / 2)
    ctx.scaleBy(x: 1 + squash, y: 1 - squash)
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

/// The icon's height above the Dock as it bounces once after the click, into the loop.
func installBounce(_ t: Double) -> Double {
    guard t >= InstallCue.click else { return 0 }
    return 22 * sin(.pi * clamp01((t - InstallCue.click) / (duration - InstallCue.click)))
}

/// The squash as the cat dives back into the icon.
func installSquash(_ t: Double) -> Double {
    let landed = InstallCue.dive + 0.15
    guard t >= landed else { return 0 }
    let age = t - landed
    return 0.14 * exp(-age * 12) * cos(age * 30)
}

/// Everything the video adds to the desktop behind the cat: the gap in the Dock, the icon sitting in it,
/// its running dot, and its name while the cursor is on it.
func installDesktop(_ t: Double) -> (CGContext) -> Void {
    { ctx in
        drawInstallDock(ctx: ctx)
        drawCrittersIcon(
            centre: CGPoint(x: InstallDock.iconCentre.x, y: InstallDock.iconCentre.y - installBounce(t)),
            size: InstallDock.iconSize, squash: installSquash(t), ctx: ctx)
        ctx.setFillColor(CGColor(gray: 0.08, alpha: 0.9))
        ctx.fillEllipse(
            in: CGRect(x: InstallDock.iconCentre.x - 1.6, y: InstallDock.dotY - 1.6, width: 3.2, height: 3.2))
        let label = clamp01((t - InstallCue.hover) / 0.08)
        drawDockLabel("Critters", over: CGPoint(x: InstallDock.iconCentre.x, y: 0), alpha: label, ctx: ctx)
    }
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

/// The tail swishing from `start`, as the app's sitting cat flicks it.
func installSwish(_ t: Double, from start: Double) -> Int {
    clipFrame(swish, every: 0.18, t - start) ?? 0
}

/// Where the cursor holds the cat to carry it: the scruff, from the left edge of its window and the ground.
let installScruff = CGPoint(x: 64, y: -104)

/// 0 to 2 s. The cat is already bursting out of its icon on the first frame. The cursor sweeps past its
/// face, and it swats it twice.
func installBurst(_ t: Double) -> Shot {
    var shot = Shot()
    shot.catX = installCatX
    shot.draw(.desktop, installDesktop(t))
    let since = t + InstallCue.burstAge
    shot.cursor = path(
        [
            Key(0, installOnIcon.x, installOnIcon.y), Key(0.45, 110, 612, easeOut), Key(0.85, 300, 668),
            Key(1.12, 336, 640, easeOut), Key(1.42, 300, 668), Key(1.75, 440, 560, easeOut),
            Key(InstallCue.pickUp, installCatX + installScruff.x, ground + installScruff.y),
        ], t)
    shot.pose.eyes = eyes(lookingAt: shot.cursor, catX: installCatX)
    // The confetti is a little ahead of the leap, so on the first frame it rings the cat rather than covers it.
    for seed in [4, 8] {
        shot.add(Confetti(at: CGPoint(x: InstallDock.iconCentre.x, y: ground - 60), age: since + 0.15, seed: seed))
    }
    if since < 0.5 {
        shot.pose = Pose(eyes: .named("happy"), mouth: "open", lift: (8 * sin(.pi * since / 0.5)).rounded())
        shot.add(Dust(at: CGPoint(x: InstallDock.iconCentre.x, y: ground), age: since, seed: 5))
    }
    if let frame = clipFrame(swatClip.0, swatClip.1, t - InstallCue.swats[1] + swatHitsAfter)
        ?? clipFrame(swatClip.0, swatClip.1, t - InstallCue.swats[0] + swatHitsAfter)
    {
        shot.pose = Pose(animation: "swat-right", frame: frame)
    }
    shot.camera = installClose
    shot.camera.zoom = ramp(t, 0, InstallCue.pickUp, 2.3, 2.4, { $0 }) + punch(t, -InstallCue.burstAge, 0.15)
    for swat in InstallCue.swats { shot.camera.zoom += punch(t, swat, 0.1) }
    shot.flash = 0.55 * exp(-since * 10)
    shot.shake =
        shake(t, -InstallCue.burstAge, 24) + shake(t, InstallCue.swats[0], 18) + shake(t, InstallCue.swats[1], 22)
    return shot
}

/// 2 to 4 s. The cursor picks the cat up by the scruff, swings it on the beat and sets it down on its spot.
/// It hangs limp from the scruff, a pose drawn only for this video by stages/install.py.
func installCarry(_ t: Double) -> Shot {
    var shot = Shot()
    shot.draw(.desktop, installDesktop(t))
    let u = t - InstallCue.pickUp
    let raise = easeOut(clamp01(u / 0.3)) * (1 - easeIn(clamp01((t - InstallCue.putDown + 0.3) / 0.3)))
    let sway = 44 * sin(2 * .pi * u) * raise
    shot.catX = (installCatX + sway).rounded()
    // Held up by the scruff, it hangs limp. Its back legs and tail lag behind the swing.
    let swing = cos(2 * .pi * u)
    let frame = abs(swing) < 0.35 ? 0 : swing > 0 ? 2 : 1
    shot.pose = Pose(lift: (10 * raise).rounded(), sprite: "cat-ginger-scruff-\(frame)")
    let held = CGPoint(x: shot.catX + installScruff.x, y: ground + installScruff.y - shot.pose.lift * spritePixel)
    if t < InstallCue.putDown {
        shot.cursor = held
        shot.cursorPress = 1
    } else {
        shot.cursor = path([Key(InstallCue.putDown, held.x, held.y), Key(InstallCue.zoomies, 420, 560, easeOut)], t)
        shot.pose = Pose(eyes: .gaze(0, 0), lift: hop(t - InstallCue.putDown, height: 3))
        shot.pose.frame = installSwish(t, from: InstallCue.putDown + 0.15)
        shot.add(Dust(at: CGPoint(x: installCatX + 64, y: ground), age: t - InstallCue.putDown, seed: 6))
    }
    shot.camera = installClose
    // Out a little while it is up, so its head stays under the caption.
    shot.camera.zoom = 2.4 - 0.5 * raise + punch(t, InstallCue.pickUp, 0.06) + punch(t, InstallCue.putDown, 0.08)
    shot.shake = shake(t, InstallCue.putDown, 10)
    return shot
}

/// Where the cat is during the zoomies.
func installZoomiesX(_ t: Double) -> Double {
    let x = path(
        [
            Key(InstallCue.zoomies, installCatX, 0), Key(InstallCue.turns[0], installCatX + 150, 0, { $0 }),
            Key(InstallCue.turns[1], installCatX - 60, 0, { $0 }), Key(InstallCue.home, installCatX, 0, { $0 }),
        ], t
    ).x
    return x.rounded()
}

/// Whether the cat is running left during the zoomies.
func installRunningLeft(_ t: Double) -> Bool { t >= InstallCue.turns[0] && t < InstallCue.turns[1] }

/// 4 to 6 s. Zoomies along the Dock, out to the right, back past home and home again.
func installZoomies(_ t: Double) -> Shot {
    var shot = Shot()
    shot.draw(.desktop, installDesktop(t))
    shot.catX = installZoomiesX(t)
    if t < InstallCue.home {
        let left = installRunningLeft(t)
        shot.pose = Pose(animation: "walk", frame: Int((t - InstallCue.zoomies) / 0.07) % 4, flipped: left)
        if !left { shot.add(SpeedLines()) }
    } else {
        shot.pose.frame = installSwish(t, from: InstallCue.home + 0.1)
    }
    for step in 0..<14 {
        let at = InstallCue.zoomies + Double(step) * 0.14
        guard at < InstallCue.home, t >= at else { continue }
        let heels = installZoomiesX(at) + (installRunningLeft(at) ? 88 : 40)
        shot.add(Dust(at: CGPoint(x: heels, y: ground), age: t - at, seed: 10 + step))
    }
    let run = Camera(x: installCatX + faceOffset.x + 40, zoom: 1.8, feet: 1350, below: 30)
    let away =
        easeInOut(clamp01((t - InstallCue.zoomies) / 0.3))
        * (1 - easeInOut(clamp01((t - InstallCue.home) / 0.4)))
    shot.camera = installBlend(installClose, run, away)
    shot.camera.zoom = lerp(2.4, 1.8, away)
    for turn in InstallCue.turns {
        shot.camera.zoom += punch(t, turn, 0.05)
        shot.shake += shake(t, turn, 8)
    }
    return shot
}

/// Where the cat lands on the cursor, left of home over Messages.
let installLandedX = installCatX - 110
let installPrey = CGPoint(x: installLandedX + 34, y: 690)

/// 6 to 9.5 s. The cursor parks on Messages. The cat locks on, wiggles its bottom, pounces on the cursor
/// and walks home proud.
func installPounce(_ t: Double) -> Shot {
    var shot = Shot()
    shot.draw(.desktop, installDesktop(t))
    shot.catX = installCatX
    shot.cursor = path(
        [
            Key(InstallCue.lockOn, 20, 600), Key(6.4, installPrey.x, installPrey.y, easeOut),
            Key(8.5, installPrey.x, installPrey.y), Key(8.8, installPrey.x - 70, 610, easeOut),
            Key(InstallCue.knead, -40, 560, easeIn),
        ], t)
    if t < InstallCue.wiggle {
        shot.pose.eyes = .named("hunting")
    } else if t < InstallCue.leap {
        shot.pose = Pose(animation: "crouch", frame: Int((t - InstallCue.wiggle) / 0.125) % 2)
    } else if t < InstallCue.landing {
        // Fast take-off and landing, slow in the middle.
        let u = (t - InstallCue.leap) / (InstallCue.landing - InstallCue.leap)
        let progress = 0.4 * u + 0.6 * (0.5 + 4 * pow(u - 0.5, 3))
        shot.catX = lerp(installCatX, installLandedX, progress).rounded()
        shot.pose = Pose(animation: "leap", flipped: true, lift: (sin(.pi * progress) * 8).rounded())
    } else if t < InstallCue.walkBack {
        shot.catX = installLandedX
        let since = t - InstallCue.landing
        shot.pose = Pose(eyes: since < 0.6 ? .named("happy") : eyes(lookingAt: shot.cursor, catX: installLandedX))
        if since < 0.5 { shot.pose.mouth = "open" }
    } else {
        let u = clamp01((t - InstallCue.walkBack) / (InstallCue.knead - InstallCue.walkBack))
        shot.catX = lerp(installLandedX, installCatX, u).rounded()
        shot.pose = Pose(animation: "walk", frame: Int((t - InstallCue.walkBack) / 0.1) % 4)
    }
    let hunt = Camera(x: installCatX + faceOffset.x - 40, zoom: 1.9, feet: 1350, below: 30)
    let pounced = Camera(x: installLandedX + 68, zoom: 2.25, feet: 1350, below: 30)
    let lean = ramp(t, InstallCue.leap, InstallCue.landing, 0, 1)
    let settle = easeInOut(clamp01((t - InstallCue.walkBack) / (InstallCue.knead - InstallCue.walkBack)))
    shot.camera = installBlend(
        installBlend(
            installClose, installBlend(hunt, pounced, lean), easeInOut(clamp01((t - InstallCue.lockOn) / 0.5))),
        installClose, settle)
    shot.camera.zoom +=
        ramp(t, InstallCue.wiggle, InstallCue.leap, 0, 0.12) * (1 - lean) + punch(t, InstallCue.landing, 0.18)
        + punch(t, InstallCue.lockOn + 0.1, 0.05)
    shot.shake = shake(t, InstallCue.landing, 26)
    shot.flash = t >= InstallCue.landing ? 0.4 * exp(-(t - InstallCue.landing) * 12) : 0
    if t >= InstallCue.leap {
        shot.add(Dust(at: CGPoint(x: installCatX + 64, y: ground), age: t - InstallCue.leap, seed: 1))
    }
    if t >= InstallCue.landing {
        shot.add(Dust(at: CGPoint(x: installLandedX + 64, y: ground), age: t - InstallCue.landing, seed: 2))
        shot.add(
            Confetti(at: CGPoint(x: installLandedX + 64, y: ground - 40), age: t - InstallCue.landing, seed: 3))
    }
    return shot
}

/// 9.5 to 14 s. The cat kneads, then yawns and sleeps. In the breakdown the cursor creeps back, the
/// cat wakes with a yawn and a stretch, and the cursor right-clicks it and picks Settings… from its menu.
func installNaps(_ t: Double) -> Shot {
    var shot = Shot()
    shot.catX = installCatX
    shot.draw(.desktop, installDesktop(t))
    switch t {
    case ..<InstallCue.yawn:
        let beat = max(0, Int((t - InstallCue.knead) / 0.25))
        shot.pose = Pose(animation: "knead", frame: beat % 2, eyes: .named("closed"))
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
        shot.draw(.front) { ctx in
            drawInstallMenu(at: installRightClick, highlighted: highlighted, alpha: appear, ctx: ctx)
        }
    }
    shot.camera = installClose
    shot.camera.x = ramp(t, InstallCue.wake, InstallCue.rightClick, installClose.x, 260)
    shot.camera.zoom =
        t < InstallCue.wake
        ? ramp(t, InstallCue.knead, InstallCue.wake, 2.4, 2.7)
        : ramp(t, InstallCue.wake, InstallCue.rightClick, 2.7, 2.2)
    return shot
}

/// 14 to 18 s. The Settings window bursts open on the drop. The cursor clicks each coat in turn and the
/// cat below changes with a pop, back to the ginger, and the window closes.
func installPicks(_ t: Double) -> Shot {
    var shot = Shot()
    shot.catX = installCatX
    shot.draw(.desktop, installDesktop(t))
    shot.coat = installChoices[installChosen(t)].0
    var keys = [Key(InstallCue.settings, installSettingsItem.x, installSettingsItem.y)]
    for (pick, index) in zip(InstallCue.picks, installPickOrder) {
        let point = installChoicePoint(index)
        keys += [Key(pick - 0.14, point.x, point.y, easeOut), Key(pick + 0.08, point.x, point.y)]
    }
    keys.append(Key(17.2, 330, 620, easeInOut))
    shot.cursor = path(keys, t)
    clicks(InstallCue.picks, at: shot.cursor!, t, into: &shot)
    let pick = InstallCue.picks.lastIndex(where: { $0 <= t })
    shot.pose = Pose(eyes: .gaze(0, 0))
    if let pick {
        let since = t - InstallCue.picks[pick]
        shot.pose = Pose(eyes: since < 0.25 ? .named("happy") : .gaze(0, 0), lift: hop(since, height: 6))
        if since < 0.2 { shot.pose.mouth = "open" }
        shot.add(Confetti(at: CGPoint(x: InstallDock.iconCentre.x, y: ground - 60), age: since, seed: 20 + pick))
        shot.flash = 0.3 * exp(-since * 14)
        shot.shake = shake(t, InstallCue.picks[pick], 14)
    }
    // The window fades as the camera dives to the cat, so only the cat and its coat fill the frame.
    let windowAlpha = 1 - clamp01((t - InstallCue.closeUp) / 0.15)
    if windowAlpha > 0 {
        shot.draw(.front) { ctx in
            ctx.saveGState()
            ctx.setAlpha(windowAlpha)
            ctx.beginTransparencyLayer(auxiliaryInfo: nil)
            drawInstallSettings(t, ctx: ctx)
            ctx.endTransparencyLayer()
            ctx.restoreGState()
        }
    }
    // Wide on the window as it opens, then down onto the cat for the coats, then back to the usual shot.
    let glowUp = Camera(x: installClose.x, zoom: 2.6, feet: 1350, below: 30)
    let dive = easeInOut(clamp01((t - InstallCue.closeUp) / 0.2))
    let back = easeInOut(clamp01((t - 17.0) / 0.6))
    shot.camera = installBlend(installBlend(installSettings, glowUp, dive), installClose, back)
    shot.camera.zoom += punch(t, InstallCue.settings, 0.08)
    for p in InstallCue.picks { shot.camera.zoom += punch(t, p, 0.14) }
    shot.flash = max(shot.flash, 0.5 * exp(-(t - InstallCue.settings) * 10))
    shot.shake += shake(t, InstallCue.settings, 18)
    return shot
}

/// 18 to 20 s. The question, then the cat dives back into its icon and the cursor clicks it. The icon
/// bounces once, and the cat bursts out of it on the first frame.
func installOutro(_ t: Double) -> Shot {
    var shot = Shot()
    shot.catX = installCatX
    shot.draw(.desktop, installDesktop(t))
    let cursor = path(
        [Key(InstallCue.dive, 330, 620), Key(InstallCue.hover, installOnIcon.x, installOnIcon.y, easeOut)], t)
    shot.cursor = cursor
    shot.pose = Pose(eyes: eyes(lookingAt: cursor, catX: installCatX), lift: hop(t - InstallCue.dive, height: 6))
    shot.pose.frame = installSwish(t, from: 18.3)
    if t >= 18.6 && t < 18.72 { shot.pose.eyes = .named("closed") }
    shot.catHidden = t >= InstallCue.dive + 0.15
    if t >= InstallCue.dive + 0.15 {
        shot.add(
            Dust(at: CGPoint(x: InstallDock.iconCentre.x, y: ground), age: t - InstallCue.dive - 0.15, seed: 7))
    }
    clicks([InstallCue.click], at: cursor, t, into: &shot)
    shot.camera = installClose
    shot.camera.zoom += punch(t, InstallCue.dive + 0.15, 0.05) + punch(t, InstallCue.click, 0.05)
    return shot
}

func installScene(_ t: Double) -> Shot {
    switch t {
    case ..<InstallCue.pickUp: installBurst(t)
    case ..<InstallCue.zoomies: installCarry(t)
    case ..<InstallCue.lockOn: installZoomies(t)
    case ..<InstallCue.knead: installPounce(t)
    case ..<InstallCue.settings: installNaps(t)
    case ..<InstallCue.question: installPicks(t)
    default: installOutro(t)
    }
}

/// On-screen text, each shown until the next one. *Stars* mark words in the accent colour. An empty
/// caption clears the screen for the menu and the Settings window.
let installCaptions: [(Double, String)] = [
    (0.0, "my Mac cat has\n*zero chill*"),
    (InstallCue.pickUp, "it *lets* you\ncarry it\n~unlike mine"),
    (InstallCue.zoomies, "it gets the\n*zoomies*"),
    (InstallCue.wiggle, "*butt wiggle*\nloading..."),
    (InstallCue.knead, "then a *nap*\n~exhausting day"),
    (InstallCue.wake, ""),
    (InstallCue.picks[0], "*calico*"),
    (InstallCue.picks[1], "*void*"),
    (InstallCue.picks[2], "*tabby*"),
    (InstallCue.picks[3], "*sphynx*"),
    (InstallCue.picks[4], "*ginger*"),
    (17.0, ""),
    (InstallCue.question, "which one would\nyou *pick*?"),
]

/// The captions in the pixel look, knocked by the swats, the put-down, the zoomies' turns, the pounce and
/// the Settings window. The coats' names land with impact frames, as they change every half-beat.
let installPixelCaptions = PixelCaptions(
    installCaptions,
    hits: (InstallCue.swats + [InstallCue.putDown] + InstallCue.turns).map { ($0, false) } + [
        (InstallCue.landing, true), (InstallCue.settings, true),
    ],
    impacts: InstallCue.picks, style: .box)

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
        // The cat is already bursting out of its icon on the first frame, then the cursor sweeps past.
        pop(0, 0.9)
        installThud(0, gain: 0.9)
        sparkle(0.04)
        whoosh(0.05, length: 0.35, gain: 0.3)
        for swat in InstallCue.swats { swipe(swat) }
        // Picked up, swung on each beat and set down.
        click(InstallCue.pickUp)
        track.add(
            at: InstallCue.pickUp, length: 0.25, gain: 0.25,
            glide(from: 260, to: 620, over: 0.2) >>> { $0 * exp(-$1 * 9) })
        for swing in [2.5, 3.0] { whoosh(swing - 0.1, length: 0.25, gain: 0.18) }
        installThud(InstallCue.putDown, gain: 0.5)
        tick(InstallCue.putDown, gain: 0.25)
        // The zoomies: a whoosh out, a whoosh at each turn, and a patter of paws.
        whoosh(InstallCue.zoomies, length: 0.45, gain: 0.45)
        for turn in InstallCue.turns { whoosh(turn - 0.05, length: 0.35, gain: 0.35) }
        for i in 0..<Int((InstallCue.home - InstallCue.zoomies) / 0.14) {
            tick(InstallCue.zoomies + Double(i) * 0.14, gain: 0.16)
        }
        // The pounce: a hit as it locks on, the wiggle, the leap and the landing, then a proud pop.
        blip(InstallCue.lockOn + 0.1, 76, gain: 0.14)
        whoosh(InstallCue.lockOn, length: 0.4, gain: 0.25)
        pounce(wiggle: InstallCue.wiggle, leap: InstallCue.leap, landing: InstallCue.landing)
        for i in 6..<8 { tick(InstallCue.wiggle + Double(i) * 0.125, gain: 0.12) }
        pop(InstallCue.landing + 0.05, 1.2)
        sparkle(InstallCue.landing + 0.1)
        for i in 0..<5 { tick(InstallCue.walkBack + Double(i) * 0.1, gain: 0.08) }
        // Kneading, purring, on the half-beats.
        purr(InstallCue.knead)
        for i in 0..<4 { tick(InstallCue.knead + Double(i) * 0.25, gain: 0.06) }
        sigh(InstallCue.yawn)
        sigh(InstallCue.wake + 0.05)
        click(InstallCue.rightClick)
        click(InstallCue.chooseSettings)
        // The Settings window on the drop.
        whoosh(Music.drop - 0.1, length: 0.3, gain: 0.4)
        pop(Music.drop, 0.8)
        installThud(Music.drop, gain: 0.8)
        // The camera dives to the cat. Each coat: a click, a thump and a pop, a step higher each time.
        whoosh(InstallCue.closeUp - 0.05, length: 0.25, gain: 0.35)
        for (i, pick) in InstallCue.picks.enumerated() {
            click(pick)
            pop(pick, 1 + 0.12 * Double(i))
            installThud(pick, gain: 0.45)
            blip(pick + 0.04, 84 + [0, 2, 4, 5, 7][i], gain: 0.08)
        }
        whoosh(InstallCue.close - 0.05, length: 0.22, gain: 0.3)
        sparkle(InstallCue.question)
        // The dive back into the icon, the click, and the icon's bounce up into the loop.
        pop(InstallCue.dive + 0.15, 0.7)
        click(InstallCue.click)
        track.add(
            at: InstallCue.click, length: 0.3, gain: 0.3,
            glide(from: 260, to: 620, over: 0.25) >>> { $0 * exp(-$1 * 8) })
        whoosh(duration - 0.15, length: 0.15, gain: 0.3)
    }
}

#endif
