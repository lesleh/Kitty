import AppKit
import SwiftUI

/// Owns the floating window, moves it when dragged and feeds what the pet senses to its brain.
/// The pet lives on top of the Dock, between its ends, and falls back onto it when dropped.
/// Also looks after the ball of yarn, which plays out along the top of the Dock.
final class PetController {
    private var brain: Brain
    private let playroom = Playroom()
    private let yarnWindow: YarnController
    /// The species the brain was made for. Choosing a pet of another species in Settings makes a new brain.
    private var species: ObjectIdentifier
    private let panel: PetPanel
    private var timer: Timer?

    /// Events since the last tick, handed to the brain on the next one.
    private var events: [PetEvent] = []
    /// True while another app fills the pet's screen and the pet is out of the way.
    private var isHiddenForFullScreen = false
    private var lastScreen: NSScreen?
    private var ticks = 0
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
    private var lastTickAt: Date?
    /// The top of the Dock, worked out every tick from the Dock's layout.
    private var shelf = Shelf(ground: 0, span: 0...0)
    /// The Dock's layout, read every 2 seconds and whenever an app starts or quits.
    private var dock: DockLayout?
    private var dockReadAt = Date.distantPast
    private var appObservers: [NSObjectProtocol] = []
    #if DEBUG
        /// A scripted take for filming, when launched with `-film YES`.
        private var film: FilmTake?
    #endif

    init() {
        let pet = Pet.current
        brain = pet.species.makeBrain(now: .now, random: Randomness())
        #if DEBUG
            if FilmTake.isRequested, let cat = pet.species as? Cat {
                brain = FilmTake.makeBrain(cat, now: .now)
                film = FilmTake(now: .now)
            }
        #endif
        species = ObjectIdentifier(type(of: pet.species))
        panel = PetPanel(size: PetView.windowSize(for: pet.art))
        yarnWindow = YarnController(playroom: playroom)
        showBrain()

        readShelf(now: .now)
        panel.setFrameOrigin(startingOrigin())
        panel.orderFrontRegardless()

        // A Dock icon comes and goes with an app, so read the Dock again straight away.
        let center = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.didLaunchApplicationNotification, NSWorkspace.didTerminateApplicationNotification] {
            appObservers.append(
                center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                    MainActor.assumeIsolated { self?.dockReadAt = .distantPast }
                })
        }

        let timer = Timer(timeInterval: 1.0 / 30, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
        // Common modes, so the pet and the yarn keep moving while a mouse button is held down.
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    /// Where the window starts: on the Dock where it was left, or at the Dock's right end, by the Trash.
    private func startingOrigin() -> CGPoint {
        #if DEBUG
            if film != nil { return FilmTake.origin(on: shelf) }
        #endif
        let centres = shelf.centres(width: panel.frame.width)
        let centre = (SavedPlacement.load(on: shelf) ?? centres.upperBound).clamped(to: centres)
        return CGPoint(x: (centre - panel.frame.width / 2).rounded(), y: shelf.ground)
    }

    /// Works out the top of the Dock, reading the Dock's layout again if it is due.
    private func readShelf(now: Date) {
        if now.timeIntervalSince(dockReadAt) >= 2 {
            dock = Dock.layout()
            dockReadAt = now
        }
        guard let screen = Dock.screen() else { return }
        shelf = Shelf.on(screen: screen.frame, visible: screen.visibleFrame, dock: dock)
    }

    private func hideDuringFullScreen() {
        // A hidden window has no screen, so remember the last one it was on.
        if let current = panel.screen { lastScreen = current }
        guard let screen = lastScreen ?? Dock.screen(), let mainScreenHeight = NSScreen.screens.first?.frame.height
        else { return }
        let covered = FullScreen.isCovered(
            screen.frame, by: FullScreen.windowsOnScreen(), mainScreenHeight: mainScreenHeight,
            ownProcessID: ProcessInfo.processInfo.processIdentifier, dockProcessID: FullScreen.dockProcessID())
        guard covered != isHiddenForFullScreen else { return }
        isHiddenForFullScreen = covered
        if covered {
            panel.orderOut(nil)
            yarnWindow.hide()
        } else {
            panel.orderFrontRegardless()
        }
    }

    /// Shows the current brain in the window.
    private func showBrain() {
        let view = PetView(
            brain: brain,
            onPet: { [weak self] in self?.events.append(.petted) },
            onDragBegan: { [weak self] translation in self?.beginDrag(translation: translation) },
            onDragChanged: { [weak self] in self?.continueDrag() },
            onDragEnded: { [weak self] in self?.endDrag() },
            onGiveYarn: { [weak self] in self?.giveYarn() }
        )
        panel.contentView = FirstClickHostingView(rootView: view)
    }

    private func tick() {
        ticks += 1
        // Check twice a second whether a full-screen app has the pet's screen.
        if ticks % 15 == 0 { hideDuringFullScreen() }
        if isHiddenForFullScreen { return }

        let now = Date.now
        let elapsed = min(lastTickAt.map { now.timeIntervalSince($0) } ?? 0, 0.1)
        lastTickAt = now
        readShelf(now: now)
        if isDragging {
            followCursor()
        } else if fallSpeed != nil {
            fall(by: elapsed)
        } else if panel.frame.minY != shelf.ground {
            // The Dock changed height, or moved to another screen.
            panel.setFrameOrigin(CGPoint(x: panel.frame.minX, y: shelf.ground))
        }
        let pet = Pet.current
        if ObjectIdentifier(type(of: pet.species)) != species {
            brain = pet.species.makeBrain(now: .now, random: Randomness())
            species = ObjectIdentifier(type(of: pet.species))
            showBrain()
        }
        let frame = panel.frame
        let petCentre = CGPoint(x: frame.midX, y: frame.minY + PetView.eyeHeight(for: pet.art))
        #if DEBUG
            if let film {
                // Still until the take starts, then with a fresh brain, so the wait does not change the take.
                guard film.time(.now) >= 0 else { return }
                if !film.hasStarted, let cat = pet.species as? Cat {
                    brain = FilmTake.makeBrain(cat, now: .now)
                    showBrain()
                }
                if film.isOver { return endFilm(film) }
                film.moveCursor(now: .now, catEyes: petCentre)
            }
        #endif

        let isHeld = isDragging || fallSpeed != nil
        let world = World(
            now: now, cursor: NSEvent.mouseLocation, position: petCentre, onScreenX: shelf.centres(width: frame.width),
            events: events, yarn: playroom.yarn,
            hand: isHeld ? CGPoint(x: frame.minX + holding.dx, y: frame.minY + holding.dy) : nil)
        events = []
        let step = brain.update(world)
        if step.dx != 0 {
            panel.setFrameOrigin(CGPoint(x: frame.minX + step.dx, y: frame.minY))
        }
        #if DEBUG
            film?.record(now: now, pose: brain.pose, window: panel.frame, cursor: world.cursor, pet: pet)
        #endif
        let room = self.room
        playroom.update(
            now: now, petX: frame.midX + step.dx, petIsAwake: !brain.isAsleep, bat: step.bat, room: room)
        yarnWindow.show(ground: shelf.ground, room: room, now: now)
    }

    #if DEBUG
        /// Saves the take's log and quits, so the next take starts afresh.
        private func endFilm(_ film: FilmTake) {
            self.film = nil
            do {
                try film.save()
                print("Film log: \(film.url.path)")
            } catch {
                print("Could not save the film log: \(error)")
            }
            NSApp.terminate(nil)
        }
    #endif

    /// The top of the screen the pet lives on.
    private var screenTop: CGFloat {
        Dock.screen()?.visibleFrame.maxY ?? panel.frame.maxY
    }

    /// The top of the Dock, as the ball of yarn sees it: the Dock's ends are its walls.
    private var room: Room {
        Room(walls: shelf.span, roof: YarnController.roof(ground: shelf.ground, screenTop: screenTop))
    }

    /// Tosses a ball of yarn in beside the pet.
    func giveYarn() {
        playroom.give(near: panel.frame.midX, room: room, now: .now)
    }

    // SwiftUI reports drag distance relative to the window, which moves with the drag.
    // Screen coordinates stay still, so we track the drag in those instead.
    private func beginDrag(translation: CGSize) {
        let mouse = NSEvent.mouseLocation
        let origin = panel.frame.origin
        grabbedAt = CGVector(dx: mouse.x - translation.width - origin.x, dy: mouse.y + translation.height - origin.y)
        holdAt = PetView.holdPoint(for: Pet.current.art).map { CGVector(dx: $0.x, dy: $0.y) } ?? grabbedAt
        holding = grabbedAt
        dragStartedAt = .now
        // Caught mid-fall, it is still held, so it does not get picked up again.
        if fallSpeed == nil { events.append(.pickedUp) }
        fallSpeed = nil
        isDragging = true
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
            holding = holdAt
            fallSpeed = 0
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
        SavedPlacement.save(x: panel.frame.midX, on: shelf)
    }
}

/// Remembers where on the Dock the pet was last put down, so it comes back to the same spot on the next launch.
/// The spot is kept as a distance from the nearer end of the Dock, so the pet stays by the same icons when the
/// Dock grows or shrinks.
enum SavedPlacement {
    private static let key = "catOnDock"

    static func save(x: CGFloat, on shelf: Shelf, to defaults: UserDefaults = .standard) {
        let fromLeft = x - shelf.span.lowerBound
        let fromRight = shelf.span.upperBound - x
        let place: [String: Any] =
            fromLeft <= fromRight
            ? ["end": "left", "distance": Double(fromLeft)]
            : ["end": "right", "distance": Double(fromRight)]
        defaults.set(place, forKey: key)
    }

    /// Where the pet's centre was, measured from the same end of the Dock now. Nil if nothing is saved.
    static func load(on shelf: Shelf, from defaults: UserDefaults = .standard) -> CGFloat? {
        guard let place = defaults.dictionary(forKey: key), let end = place["end"] as? String,
            let distance = place["distance"] as? Double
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
