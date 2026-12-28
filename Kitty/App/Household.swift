import AppKit

/// Runs every pet on the desktop, one `PetController` for each pet chosen in Settings, and looks after what they
/// share: the top of the Dock, the ball of yarn, and getting out of the way of full-screen apps.
final class Household {
    /// The pets on the desktop, in the order chosen. Never empty once running.
    private var pets: [PetController] = []
    private let playroom = Playroom()
    private let playtime = Playtime(
        tuning: Playtime.Tuning(walkSpeed: CatTuning().walkSpeed, swatFor: CatTuning().swatClip.duration))
    private let yarnWindow: YarnController
    private var timer: Timer?

    /// True while another app fills the pets' screen and the pets are out of the way.
    private var isHiddenForFullScreen = false
    private var lastScreen: NSScreen?
    private var ticks = 0
    private var lastTickAt: Date?
    /// The top of the Dock, worked out every tick from the Dock's layout.
    private var shelf = Shelf(ground: 0, span: 0...0)
    /// The Dock's layout, read every 2 seconds and whenever an app starts or quits.
    private var dock: DockLayout?
    private var dockReadAt = Date.distantPast
    private var appObservers: [NSObjectProtocol] = []
    #if DEBUG
        /// A scripted take for filming, when launched with `-film YES`. It films the first pet only.
        private var film: FilmTake?
    #endif

    init() {
        yarnWindow = YarnController(playroom: playroom)
        #if DEBUG
            if FilmTake.isRequested { film = FilmTake(now: .now) }
        #endif
        readShelf(now: .now)
        choose(Pet.chosen)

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
        // Common modes, so the pets and the yarn keep moving while a mouse button is held down.
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    /// Tosses a ball of yarn in beside the first pet.
    func giveYarn() {
        guard let first = pets.first else { return }
        giveYarn(near: first.centreX)
    }

    private func giveYarn(near x: CGFloat) {
        playroom.give(near: x, room: room, now: .now)
    }

    /// Puts the pets in `chosen` on the desktop and takes the rest away. A pet swapped for another hands over its
    /// window, so the new pet appears where the old one sat.
    private func choose(_ chosen: [Pet]) {
        var chosen = chosen
        #if DEBUG
            if film != nil { chosen = Array(chosen.prefix(1)) }
        #endif
        let before = pets
        var leaving = before.filter { !chosen.contains($0.pet) }
        pets = []
        for pet in chosen {
            if let staying = before.first(where: { $0.pet == pet }) {
                pets.append(staying)
            } else if !leaving.isEmpty {
                let swapped = leaving.removeFirst()
                swapped.become(pet)
                pets.append(swapped)
            } else {
                pets.append(makePet(pet))
            }
        }
        for pet in leaving { pet.hide() }
    }

    private func makePet(_ pet: Pet) -> PetController {
        PetController(
            pet: pet, centre: startingCentre(for: pet), shelf: shelf, screenTop: screenTop,
            onGiveYarn: { [weak self] x in self?.giveYarn(near: x) })
    }

    /// Where a new pet starts: on the Dock where it was left, or at the Dock's right end, by the Trash. It moves
    /// aside rather than sit on a pet already there.
    private func startingCentre(for pet: Pet) -> CGFloat {
        let width = PetView.windowSize(for: pet.art).width
        #if DEBUG
            if film != nil { return FilmTake.origin(on: shelf, width: width).x + width / 2 }
        #endif
        let centres = shelf.centres(width: width)
        let wanted = (SavedPlacement.load(for: pet, on: shelf) ?? centres.upperBound).clamped(to: centres)
        return Self.spot(near: wanted, apartFrom: pets.map(\.centreX), by: width, within: centres).rounded()
    }

    /// The spot in `centres` nearest `wanted` that is at least `gap` from every spot in `others`, trying steps of
    /// `gap` left, then right. `wanted` itself when there is no such spot.
    static func spot(
        near wanted: CGFloat, apartFrom others: [CGFloat], by gap: CGFloat, within centres: ClosedRange<CGFloat>
    ) -> CGFloat {
        guard gap > 0 else { return wanted }
        let steps = Int(((centres.upperBound - centres.lowerBound) / gap).rounded(.up))
        for step in 0...steps {
            for x in [wanted - CGFloat(step) * gap, wanted + CGFloat(step) * gap]
            where centres.contains(x) && others.allSatisfy({ abs($0 - x) >= gap }) {
                return x
            }
        }
        return wanted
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
        // A hidden window has no screen, so remember the last one the pets were on.
        if let current = pets.first?.screen { lastScreen = current }
        guard let screen = lastScreen ?? Dock.screen(), let mainScreenHeight = NSScreen.screens.first?.frame.height
        else { return }
        let covered = FullScreen.isCovered(
            screen.frame, by: FullScreen.windowsOnScreen(), mainScreenHeight: mainScreenHeight,
            ownProcessID: ProcessInfo.processInfo.processIdentifier, dockProcessID: FullScreen.dockProcessID())
        guard covered != isHiddenForFullScreen else { return }
        isHiddenForFullScreen = covered
        if covered {
            for pet in pets { pet.hide() }
            yarnWindow.hide()
        } else {
            for pet in pets { pet.show() }
        }
    }

    private func tick() {
        ticks += 1
        // Check twice a second whether a full-screen app has the pets' screen.
        if ticks % 15 == 0 { hideDuringFullScreen() }
        if isHiddenForFullScreen { return }

        let now = Date.now
        let elapsed = min(lastTickAt.map { now.timeIntervalSince($0) } ?? 0, 0.1)
        lastTickAt = now
        readShelf(now: now)
        let chosen = Pet.chosen
        if chosen != pets.map(\.pet) { choose(chosen) }
        let screenTop = self.screenTop
        for pet in pets {
            pet.settle(by: elapsed, on: shelf, screenTop: screenTop)
        }
        #if DEBUG
            if let film, let first = pets.first {
                // Still until the take starts, then with a fresh brain, so the wait does not change the take.
                guard film.time(.now) >= 0 else { return }
                if !film.hasStarted { first.startTake(now: .now) }
                if film.isOver { return endFilm(film) }
                film.moveCursor(now: .now, catEyes: first.eyes)
            }
        #endif

        let cursor = NSEvent.mouseLocation
        let neighbours = Self.neighbours(
            of: pets.map {
                Neighbour(x: $0.centreX, isOnLeft: false, isIdle: $0.isIdle, isPlayingTogether: $0.isPlayingTogether)
            })
        let games = startGames(now: now)
        // Two pets can hit the ball in the same tick. The first one to hit it wins.
        var bat: CGVector?
        for (index, pet) in pets.enumerated() {
            let step = pet.think(
                now: now, cursor: cursor, yarn: playroom.yarn, neighbours: neighbours[index], game: games?[index])
            bat = bat ?? step.bat
        }
        #if DEBUG
            if let film, let first = pets.first {
                film.record(now: now, pose: first.pose, window: first.frame, cursor: cursor, pet: first.pet)
            }
        #endif
        // A ball that turns up on its own rolls towards a pet that is awake.
        guard let player = pets.first(where: { !$0.isAsleep }) ?? pets.first else { return }
        let room = self.room
        playroom.update(now: now, petX: player.centreX, petIsAwake: !player.isAsleep, bat: bat, room: room)
        yarnWindow.show(ground: shelf.ground, room: room, now: now)
    }

    private func startGames(now: Date) -> [Game]? {
        playtime.update(
            now: now,
            players: pets.map {
                Playtime.Player(x: $0.centreX, isIdle: $0.isIdle, onScreenX: shelf.centres(width: $0.width))
            })
    }

    /// What each pet sees of the others, from how every pet is now. `isOnLeft` is worked out here.
    static func neighbours(of pets: [Neighbour]) -> [[Neighbour]] {
        pets.indices.map { index in
            pets.indices.filter { $0 != index }.map { other in
                var neighbour = pets[other]
                let x = pets[index].x
                neighbour.isOnLeft = neighbour.x < x || (neighbour.x == x && other < index)
                return neighbour
            }
        }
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

    /// The top of the screen the pets live on.
    private var screenTop: CGFloat {
        Dock.screen()?.visibleFrame.maxY ?? shelf.ground
    }

    /// The top of the Dock, as the ball of yarn sees it: the Dock's ends are its walls.
    private var room: Room {
        Room(walls: shelf.span, roof: YarnController.roof(ground: shelf.ground, screenTop: screenTop))
    }
}
