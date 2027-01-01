import AppKit
import CoreGraphics
import Foundation
import Testing

@testable import Kitty

struct FilmTakeTests {
    private let script = FilmScript(keys: [
        .init(at: 0, x: 0, y: 0), .init(at: 1, x: 0, y: 0), .init(at: 2, x: 100, y: 50),
    ])

    @Test func theCursorHoldsBetweenKeysInTheSamePlace() {
        #expect(script.offset(at: 0.5) == .zero)
    }

    @Test func theCursorEasesFromOneKeyToTheNext() {
        #expect(script.offset(at: 1.5) == CGVector(dx: 50, dy: 25))
        #expect(script.offset(at: 1.1).dx < 10)
    }

    @Test func theCursorStaysOnTheLastKeyAfterTheScriptEnds() {
        #expect(script.offset(at: 9) == CGVector(dx: 100, dy: 50))
    }

    @Test func theTakeRunsInOrderAndLastsPastTheVideo() {
        let keys = FilmScript.take.keys
        #expect(zip(keys, keys.dropFirst()).allSatisfy { $0.at < $1.at })
        #expect(FilmScript.take.duration > FilmScript.frameZero + 16)
    }

    @Test func theTakeParksTheCursorInThePounceZoneBeforeEachPounce() {
        let zone = CatTuning().pounceZone
        // Before the first pounce, from where the cat starts. Before the second, from where the first lands it.
        let first = FilmScript.take.offset(at: FilmScript.frameZero - 1)
        let second = FilmScript.take.offset(at: FilmScript.frameZero + 13)
        let landed = first.dx + CatTuning().pounceLandShort
        for offset in [first, CGVector(dx: second.dx - landed, dy: second.dy)] {
            #expect((zone.minX...zone.maxX).contains(abs(offset.dx)))
            #expect((zone.minY...zone.maxY).contains(offset.dy))
        }
    }

    @Test func aTickIsLoggedAsOneLineOfJSON() throws {
        let pose = Pose(animation: "swat-left", frame: 2, eyes: .named("hunting"), lift: 3)
        let line = FilmTake.line(
            t: 1.23456, pose: pose, window: CGRect(x: 10, y: 20, width: 128, height: 160), cursor: CGPoint(x: 5, y: 6),
            pet: .calicoCat)
        let fields = try #require(JSONSerialization.jsonObject(with: Data(line.utf8)) as? [String: Any])
        #expect(fields["t"] as? Double == 1.235)
        #expect(fields["animation"] as? String == "swat-left")
        #expect(fields["frame"] as? Int == 2)
        #expect((fields["eyes"] as? [String: String])?["named"] == "hunting")
        #expect(fields["lift"] as? Int == 3)
        #expect(fields["pet"] as? String == "calicoCat")
        #expect(fields["window"] as? [Double] == [10, 20, 128, 160])
        #expect(!line.contains("\n"))
    }

    @Test(arguments: [(Pet.blackCat, 1285), (.calicoCat, 1173)])
    func theCatStartsOnTopOfTheDockByTheTrash(pet: Pet, x: CGFloat) {
        let shelf = Shelf(ground: 88, span: 315...1413)
        let width = PetView.windowSize(for: pet.art).width
        let origin = FilmTake.origin(on: shelf, width: width)
        #expect(origin == CGPoint(x: x, y: 88))
        // As far right as it can sit, so it does not walk at the start of the take.
        #expect(origin.x + width / 2 == shelf.centres(width: width).upperBound)
    }

    @Test func theTakeWaitsForItsLeadIn() {
        let launch = Date(timeIntervalSinceReferenceDate: 0)
        let take = FilmTake(leadIn: 20, now: launch)
        #expect(take.time(launch + 19.9) < 0)
        #expect(take.time(launch + 20) == 0)
        #expect(!take.hasStarted)
    }

    /// Plays a take against the cat's brain at 30 ticks a second without moving the real cursor. Returns when each
    /// animation starts, in take seconds, and how far the cat had moved by then.
    static func simulate(_ script: FilmScript, until end: TimeInterval) throws -> [(
        at: TimeInterval, animation: String, dx: CGFloat
    )] {
        let pet = Pet.blackCat
        let cat = try #require(pet.species as? Cat)
        let start = Date(timeIntervalSinceReferenceDate: 0)
        let brain = FilmTake.makeBrain(cat, now: start)
        let size = PetView.windowSize(for: pet.art)
        let eyeHeight = PetView.eyeHeight(for: pet.art)
        let startX: CGFloat = 1223
        var x = startX
        let eyes = CGPoint(x: x + size.width / 2, y: 88 + eyeHeight)
        var changes: [(at: TimeInterval, animation: String, dx: CGFloat)] = []
        for tick in 0...Int(end * 30) {
            let t = Double(tick) / 30
            let offset = script.offset(at: t)
            let world = World(
                now: start + t, cursor: CGPoint(x: eyes.x + offset.dx, y: eyes.y + offset.dy),
                position: CGPoint(x: x + size.width / 2, y: eyes.y), onScreenX: 64...1664)
            x += brain.update(world).dx
            let animation = brain.pose.animation.rawValue
            if animation != changes.last?.animation { changes.append((t, animation, x - startX)) }
        }
        return changes
    }

    @Test func theTakePlaysInTheRightOrder() throws {
        let animations = try Self.simulate(.take, until: FilmScript.frameZero + 16).map(\.animation)
        let swat = ["swat.left", "sit"]
        let pounce = ["pounce", "leap", "crouch", "sit"]
        #expect(
            animations == ["sit"] + pounce + swat + swat + swat + ["swat.right", "sit", "knead", "sit"] + pounce + [
                "swat.right", "sit",
            ])
    }

    @Test func bothPouncesAreMidLeapOnTheirBeats() throws {
        let leaps = try Self.simulate(.take, until: FilmScript.frameZero + 16).filter { $0.animation == "leap" }
        // A leap lasts 0.4 seconds, so mid-leap is about 0.2 seconds after it starts.
        for (leap, beat) in zip(leaps, [FilmScript.frameZero, FilmScript.frameZero + 14]) {
            #expect(abs(leap.at + 0.2 - beat) < 0.1)
        }
        #expect(leaps.count == 2)
    }

    @Test func theTakeStaysRightOfTheXcodeIcon() throws {
        // The filming Mac's Dock: its right end, 43 points right of the Trash's centre, and the Xcode icon's left
        // edge. Then where the cat's window and eyes start.
        let dockEnd: CGFloat = 1351
        let xcode = dockEnd - 296
        let width = PetView.windowSize(for: Pet.blackCat.art).width
        let startX = FilmTake.origin(on: Shelf(ground: 88, span: 0...dockEnd), width: width).x
        let eyes = startX + width / 2
        let changes = try Self.simulate(.take, until: FilmScript.frameZero + 16)
        // Where she sits: a swat's lunge takes her a few points either side of it and back.
        #expect(changes.filter { $0.animation == "sit" }.map(\.dx).min() == FilmScript.landsAt)
        #expect(startX + FilmScript.landsAt >= xcode + 20)
        let cursor = stride(from: 0, through: FilmScript.take.duration, by: 1.0 / 30).map {
            eyes + FilmScript.take.offset(at: $0).dx
        }
        #expect(try #require(cursor.min()) >= xcode + 20)
    }

    @Test func theRecordingIsUnder5Seconds() throws {
        let cues = FilmScript.take.cues
        let start = try #require(cues.first { $0.sound == "Tink" })
        let stop = try #require(cues.first { $0.sound == "Pop" })
        #expect(stop.at - start.at < 5)
        // Time to start recording after the tink, and the pop after the last frame the video uses.
        #expect(FilmScript.footage.lowerBound - start.at >= 0.9)
        #expect(stop.at > FilmScript.footage.upperBound)
    }

    @Test func theCueSoundsAreThere() {
        for cue in FilmScript.take.cues { #expect(NSSound(named: cue.sound) != nil) }
    }

    @Test func aTakeLeavesTheCatWhereItsPouncesPutIt() {
        let tuning = FilmTake.tuning(CatTuning())
        #expect(tuning.shortestWalk > 10_000)
        #expect(tuning.shortestZoom > 10_000)
    }
}
