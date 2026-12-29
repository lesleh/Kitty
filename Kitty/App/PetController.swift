import AppKit
import SwiftUI

/// One pet on the desktop: owns its floating window, moves it when dragged and feeds what the pet senses to its
/// brain. The pet lives on top of the Dock, between its ends, and falls back onto it when dropped.
/// `Household` runs it, along with anything the pets share.
final class PetController {
    private(set) var pet: Pet
    private var brain: Brain
    private let panel: PetPanel
    /// Tosses a ball of yarn in beside a spot on the Dock.
    private let onGiveYarn: (CGFloat) -> Void

    /// Events since the last tick, handed to the brain on the next one.
    private var events: [PetEvent] = []
    private var isDragging = false
    private var dragStartedAt = Date.distantPast
    /// Where the cursor grabbed the window, from its origin, and where it ends up holding it: the pet's
    /// hold point, if its art has one.
    private var grabbedAt: CGVector = .zero
    private var holdAt: CGVector = .zero
    /// Where the cursor holds the window now, sliding from `grabbedAt` to `holdAt`.
    private var holding: CGVector = .zero
    /// How long the pet takes to slide from where it was grabbed to hanging from its hold point.
    private static let snapFor: TimeInterval = 0.12
    /// How fast the pet is falling after a drop, in points a second, or nil when it is not.
    private var fallSpeed: CGFloat?
    /// Points a second, every second: a little stronger than the yarn's, so a drop looks quick.
    private static let gravity: CGFloat = 2000
    /// The top of the Dock and the top of its screen, as of the last tick.
    private var shelf: Shelf
    private var screenTop: CGFloat

    /// Puts the pet on the Dock with its centre at `centre`.
    init(pet: Pet, centre: CGFloat, shelf: Shelf, screenTop: CGFloat, onGiveYarn: @escaping (CGFloat) -> Void) {
        self.pet = pet
        self.shelf = shelf
        self.screenTop = screenTop
        self.onGiveYarn = onGiveYarn
        brain = pet.species.makeBrain(now: .now, random: Randomness())
        let size = PetView.windowSize(for: pet.art)
        panel = PetPanel(size: size)
        showBrain()
        panel.setFrameOrigin(CGPoint(x: (centre - size.width / 2).rounded(), y: shelf.ground))
        panel.orderFrontRegardless()
    }

    var centreX: CGFloat { panel.frame.midX }
    var width: CGFloat { panel.frame.width }
    var isAsleep: Bool { brain.isAsleep }
    var isIdle: Bool { brain.isIdle && !isDragging && fallSpeed == nil }
    var isPlayingTogether: Bool { brain.isPlayingTogether }
    var screen: NSScreen? { panel.screen }

    /// The middle of the pet's eyes, on screen.
    var eyes: CGPoint {
        CGPoint(x: panel.frame.midX, y: panel.frame.minY + PetView.eyeHeight(for: pet.art))
    }

    /// Turns this pet into another where it sits. It gets a new brain if its own does not suit the new pet.
    func become(_ newPet: Pet) {
        if !pet.species.canShareBrain(with: newPet.species) {
            brain = newPet.species.makeBrain(now: .now, random: Randomness())
        }
        pet = newPet
        // Cats come in different sizes, so the window grows or shrinks about its middle.
        let size = PetView.windowSize(for: pet.art)
        let centre = centreX.clamped(to: shelf.centres(width: size.width))
        let origin = CGPoint(x: (centre - size.width / 2).rounded(), y: panel.frame.minY)
        panel.setFrame(CGRect(origin: origin, size: size), display: false)
        showBrain()
    }

    func show() {
        panel.orderFrontRegardless()
    }

    func hide() {
        panel.orderOut(nil)
    }

    /// Shows the current brain in the window.
    private func showBrain() {
        let view = PetView(
            pet: pet,
            brain: brain,
            onPet: { [weak self] in self?.events.append(.petted) },
            onDragBegan: { [weak self] translation in self?.beginDrag(translation: translation) },
            onDragChanged: { [weak self] in self?.continueDrag() },
            onDragEnded: { [weak self] in self?.endDrag() },
            onGiveYarn: { [weak self] in
                guard let self else { return }
                onGiveYarn(centreX)
            }
        )
        panel.contentView = FirstClickHostingView(rootView: view)
    }

    /// Moves the pet with the cursor, the fall or the Dock, before it thinks. Call on every tick.
    func settle(by elapsed: TimeInterval, on shelf: Shelf, screenTop: CGFloat) {
        self.shelf = shelf
        self.screenTop = screenTop
        if isDragging {
            followCursor()
        } else if fallSpeed != nil {
            fall(by: elapsed)
        } else if panel.frame.minY != shelf.ground {
            // The Dock changed height, or moved to another screen.
            panel.setFrameOrigin(CGPoint(x: panel.frame.minX, y: shelf.ground))
        }
    }

    /// Hands the brain what the pet senses, and moves the pet as far as it walked. Call on every tick, after
    /// `settle`. Returns what the pet did.
    func think(now: Date, cursor: CGPoint, yarn: Yarn?, neighbours: [Neighbour], game: Game?) -> BrainStep {
        let frame = panel.frame
        let world = World(
            now: now, cursor: cursor, position: eyes, onScreenX: shelf.centres(width: frame.width),
            events: events, yarn: yarn,
            hand: isDragging ? CGPoint(x: frame.minX + holding.dx, y: frame.minY + holding.dy) : nil,
            neighbours: neighbours, game: game)
        events = []
        let step = brain.update(world)
        if step.dx != 0 {
            panel.setFrameOrigin(CGPoint(x: frame.minX + step.dx, y: frame.minY))
        }
        return step
    }

    #if DEBUG
        var pose: Pose { brain.pose }
        var frame: CGRect { panel.frame }

        /// Swaps in a fresh brain for a filmed take, so every take starts the same way.
        func startTake(now: Date) {
            guard let cat = pet.species as? Cat else { return }
            brain = FilmTake.makeBrain(cat, now: now)
            showBrain()
        }
    #endif

    // SwiftUI reports drag distance relative to the window, which moves with the drag.
    // Screen coordinates stay still, so we track the drag in those instead.
    private func beginDrag(translation: CGSize) {
        let mouse = NSEvent.mouseLocation
        let origin = panel.frame.origin
        grabbedAt = CGVector(dx: mouse.x - translation.width - origin.x, dy: mouse.y + translation.height - origin.y)
        holdAt = PetView.holdPoint(for: pet.art).map { CGVector(dx: $0.x, dy: $0.y) } ?? grabbedAt
        holding = grabbedAt
        dragStartedAt = .now
        fallSpeed = nil
        isDragging = true
        events.append(.pickedUp)
    }

    private func continueDrag() {
        followCursor()
    }

    /// Keeps the pet under the cursor, sliding it over the first moments of the drag to hang from its hold point.
    /// It goes no further than the ends of the Dock, and no lower than its top.
    private func followCursor() {
        let mouse = NSEvent.mouseLocation
        let t = min(1, Date.now.timeIntervalSince(dragStartedAt) / Self.snapFor)
        let eased = 1 - pow(1 - t, 3)
        holding = CGVector(
            dx: grabbedAt.dx + (holdAt.dx - grabbedAt.dx) * eased, dy: grabbedAt.dy + (holdAt.dy - grabbedAt.dy) * eased
        )
        let size = panel.frame.size
        let centre = (mouse.x - holding.dx + size.width / 2).clamped(to: shelf.centres(width: size.width))
        let highest = max(shelf.ground, screenTop - size.height)
        let y = (mouse.y - holding.dy).clamped(to: shelf.ground...highest)
        panel.setFrameOrigin(CGPoint(x: (centre - size.width / 2).rounded(), y: y.rounded()))
    }

    /// Lets go: a pet held above the Dock falls back onto it.
    private func endDrag() {
        isDragging = false
        if panel.frame.minY > shelf.ground {
            fallSpeed = 0
            events.append(.letGo)
        } else {
            putDown(fell: false)
        }
    }

    /// Drops the pet by `elapsed` seconds of falling, and puts it down once it reaches the Dock.
    private func fall(by elapsed: TimeInterval) {
        guard var speed = fallSpeed else { return }
        speed += Self.gravity * CGFloat(elapsed)
        fallSpeed = speed
        let y = panel.frame.minY - speed * CGFloat(elapsed)
        if y <= shelf.ground {
            putDown(fell: true)
        } else {
            panel.setFrameOrigin(CGPoint(x: panel.frame.minX, y: y.rounded()))
        }
    }

    private func putDown(fell: Bool) {
        fallSpeed = nil
        panel.setFrameOrigin(CGPoint(x: panel.frame.minX, y: shelf.ground))
        events.append(.dropped(x: panel.frame.midX))
        if fell { events.append(.landed) }
        SavedPlacement.save(x: panel.frame.midX, for: pet, on: shelf)
    }
}

/// Remembers where on the Dock each pet was last put down, so it comes back to the same spot on the next launch.
/// The spot is kept as a distance from the nearer end of the Dock, so the pet stays by the same icons when the
/// Dock grows or shrinks.
enum SavedPlacement {
    /// Where Kitty kept the spot when it showed one pet. A pet with no spot of its own starts there.
    private static let sharedKey = "catOnDock"

    private static func key(for pet: Pet) -> String { "\(sharedKey).\(pet.rawValue)" }

    static func save(x: CGFloat, for pet: Pet, on shelf: Shelf, to defaults: UserDefaults = .standard) {
        let fromLeft = x - shelf.span.lowerBound
        let fromRight = shelf.span.upperBound - x
        let place: [String: Any] =
            fromLeft <= fromRight
            ? ["end": "left", "distance": Double(fromLeft)]
            : ["end": "right", "distance": Double(fromRight)]
        defaults.set(place, forKey: key(for: pet))
    }

    /// Where the pet's centre was, measured from the same end of the Dock now. Nil if nothing is saved.
    static func load(for pet: Pet, on shelf: Shelf, from defaults: UserDefaults = .standard) -> CGFloat? {
        guard
            let place = defaults.dictionary(forKey: key(for: pet)) ?? defaults.dictionary(forKey: sharedKey),
            let end = place["end"] as? String, let distance = place["distance"] as? Double
        else { return nil }
        switch end {
        case "left": return shelf.span.lowerBound + distance
        case "right": return shelf.span.upperBound - distance
        default: return nil
        }
    }
}

/// A borderless, see-through window that floats above other windows on every desktop.
final class PetPanel: NSPanel {
    init(size: CGSize) {
        super.init(
            contentRect: CGRect(origin: .zero, size: size),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        level = .floating
        hidesOnDeactivate = false
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
    }

    override var canBecomeKey: Bool { true }
}

/// Reacts to the first click even when Kitty is not the active app.
final class FirstClickHostingView<Content: View>: NSHostingView<Content> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}
