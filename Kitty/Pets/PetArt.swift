import Foundation

/// Everything one pet looks like: its animations by name, the parts drawn on top, and where they go.
/// All animation frames are 32 x 32 sprite pixels.
struct PetArt {
    /// Where something is drawn, in sprite pixels from the top-left.
    struct Point {
        let x: Int
        let y: Int
    }

    /// A sprite and where it goes.
    struct Placed {
        let sprite: Sprite
        let at: Point

        init(_ sprite: Sprite, at: Point) {
            self.sprite = sprite
            self.at = at
        }
    }

    /// Eyes and mouths, drawn over animations that leave the face to the app.
    struct Face {
        /// Open eyes by where the pet looks, each with its pupil moved a pixel that way.
        let eyesOpen: [Gaze: Sprite]
        /// Every other pair of eyes, such as closed ones, by name.
        let eyes: [FaceName: Sprite]
        /// Mouths by name, each drawn over the closed mouth in a frame.
        let mouths: [FaceName: Sprite]
        /// Top-left corner of each eye, from the top-left of a frame.
        let eyesAt: [Point]
        /// Top-left corner of every mouth, from the top-left of a frame.
        let mouthAt: Point
    }

    let animations: [AnimationName: [Sprite]]
    let face: Face
    /// Effects by name, placed in window grid pixels (the effects rows above the pet included).
    let effects: [EffectName: [Placed]]

    /// The frames for an animation. Every pet must have `sit`, which stands in for anything missing.
    func frames(_ name: AnimationName) -> [Sprite] {
        animations[name] ?? animations[.sit] ?? []
    }
}
