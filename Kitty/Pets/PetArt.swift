import Foundation

/// Everything one pet looks like: its animations by name, the parts drawn on top, and where they go.
/// All animation frames are 32 x 32 sprite pixels.
struct PetArt {
    /// Where something is drawn, in sprite pixels from the top-left.
    struct Point {
        let x: Int
        let y: Int
    }

    /// Eyes and mouth, drawn over animations that leave the face to the app.
    struct Face {
        let eyeOpen: Sprite
        let eyeHunting: Sprite
        let eyeHappy: Sprite
        let eyeClosed: Sprite
        let mouthOpen: Sprite
        let mouthYawn: Sprite
        /// Drawn at `mouth` over a closed mouth.
        let tongue: Sprite
        /// Top-left corner of each eye, from the top-left of a frame.
        let eyes: [Point]
        /// The pupil inside `eyeOpen` when looking straight ahead. It moves a pixel towards what the pet watches.
        let pupil: (x: Int, y: Int, width: Int, height: Int)
        /// Top-left corner of `mouthOpen`, from the top-left of a frame.
        let mouth: Point
    }

    /// Effects drawn around the pet, in window grid rows (the effects area above the pet included).
    struct Effects {
        let heart: Sprite
        /// The heart is centred across the window; this is its top row.
        let heartTop: Int
        let smallZ: Sprite
        let smallZAt: Point
        let bigZ: Sprite
        let bigZAt: Point
        let purr: Sprite
        let purrAt: Point
    }

    let animations: [AnimationName: [Sprite]]
    let face: Face
    let effects: Effects

    /// The frames for an animation. Every pet must have `sit`, which stands in for anything missing.
    func frames(_ name: AnimationName) -> [Sprite] {
        animations[name] ?? animations[.sit] ?? []
    }
}
