import AppKit
import SwiftUI

/// Owns the floating window, moves it when dragged and feeds what the pet senses to its brain.
/// Also looks after the ball of yarn, which plays out along the pet's ground.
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
    /// How long the pet takes to slide from where it was grabbed to hanging from its hold point.
    private static let snapFor: TimeInterval = 0.12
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

        if let origin = startingOrigin() { panel.setFrameOrigin(origin) }
        panel.orderFrontRegardless()

        let timer = Timer(timeInterval: 1.0 / 30, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
        // Common modes, so the pet and the yarn keep moving while a mouse button is held down.
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    /// Where the window starts: where it was left, or near the bottom-right corner of the screen.
    private func startingOrigin() -> CGPoint? {
        #if DEBUG
            if film != nil, let screen = NSScreen.screens.first?.visibleFrame { return FilmTake.origin(on: screen) }
        #endif
        if let saved = SavedPlacement.load(size: panel.frame.size) { return saved }
        guard let screen = NSScreen.main?.visibleFrame else { return nil }
        return CGPoint(x: screen.maxX - panel.frame.width - 40, y: screen.minY + 40)
    }

    private func hideDuringFullScreen() {
        // A hidden window has no screen, so remember the last one it was on.
        if let current = panel.screen { lastScreen = current }
        guard let screen = lastScreen ?? NSScreen.main, let mainScreenHeight = NSScreen.screens.first?.frame.height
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

        if isDragging { followCursor() }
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

        // The pet walks along its current height, without leaving the screen it is on.
        let screen = self.screen
        let walls = screen.minX...max(screen.minX, screen.maxX)
        let lowest = walls.lowerBound + frame.width / 2
        let onScreenX = lowest...max(lowest, walls.upperBound - frame.width / 2)

        let now = Date.now
        let world = World(
            now: now, cursor: NSEvent.mouseLocation, position: petCentre, onScreenX: onScreenX, events: events,
            yarn: playroom.yarn)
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
        yarnWindow.show(ground: frame.minY, room: room, now: now)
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

    /// The visible part of the screen the pet is on.
    private var screen: CGRect {
        (panel.screen ?? NSScreen.main)?.visibleFrame ?? panel.frame
    }

    /// The screen the pet is on, as the ball of yarn sees it from the pet's ground.
    private var room: Room {
        let screen = self.screen
        return Room(
            walls: screen.minX...max(screen.minX, screen.maxX),
            roof: YarnController.roof(ground: panel.frame.minY, screenTop: screen.maxY))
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
        dragStartedAt = .now
        isDragging = true
        events.append(.pickedUp)
    }

    private func continueDrag() {
        followCursor()
    }

    /// Keeps the pet under the cursor, sliding it over the first moments of the drag to hang from its hold point.
    private func followCursor() {
        let mouse = NSEvent.mouseLocation
        let t = min(1, Date.now.timeIntervalSince(dragStartedAt) / Self.snapFor)
        let eased = 1 - pow(1 - t, 3)
        let offset = CGVector(
            dx: grabbedAt.dx + (holdAt.dx - grabbedAt.dx) * eased, dy: grabbedAt.dy + (holdAt.dy - grabbedAt.dy) * eased
        )
        panel.setFrameOrigin(CGPoint(x: (mouse.x - offset.dx).rounded(), y: (mouse.y - offset.dy).rounded()))
    }

    private func endDrag() {
        isDragging = false
        events.append(.dropped(x: panel.frame.midX))
        SavedPlacement.save(panel.frame.origin)
    }
}

/// Remembers where the pet was last dropped, so it comes back to the same spot on the next launch.
enum SavedPlacement {
    private static let key = "catOrigin"

    static func save(_ origin: CGPoint, to defaults: UserDefaults = .standard) {
        defaults.set([Double(origin.x), Double(origin.y)], forKey: key)
    }

    /// The saved window origin, or nil if there is none or the pet would no longer be on any screen.
    /// `screens` are whole screen frames, not visible frames: the pet may sit over the Dock if you put it there.
    static func load(
        size: CGSize,
        screens: [CGRect] = NSScreen.screens.map(\.frame),
        from defaults: UserDefaults = .standard
    ) -> CGPoint? {
        guard let values = defaults.array(forKey: key) as? [Double], values.count == 2 else {
            return nil
        }
        let origin = CGPoint(x: values[0], y: values[1])
        let centre = CGPoint(x: origin.x + size.width / 2, y: origin.y + size.height / 2)
        guard screens.contains(where: { $0.contains(centre) }) else { return nil }
        return origin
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
