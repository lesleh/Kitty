import Foundation

/// Everything one pet looks like: its animations by name, the parts drawn on top, and where they go.
/// All of a pet's frames are the same size.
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
        /// Where the eye sprite goes, from the top-left of a frame: once for each eye, or once if the sprite has both.
        let eyesAt: [Point]
        /// Top-left corner of every mouth, from the top-left of a frame.
        let mouthAt: Point
    }

    let animations: [AnimationName: [Sprite]]
    let face: Face
    /// Effects by name, placed in window grid pixels (the effects rows above the pet included).
    let effects: [EffectName: [Placed]]
    /// Rows of sprite pixels above the pet, so its effects fit in the window.
    let effectsRows: Int
    /// Where the cursor holds the pet when it is picked up, from the top-left of a frame. Nil holds it wherever
    /// it was grabbed.
    var holdAt: Point? = nil
    /// Animations whose frames have the eyes drawn in, because the head is not where it is when the pet sits. The
    /// app draws no eyes over them.
    var ownEyes: Set<AnimationName> = []
    /// Empty rows above the sitting pet, which only taller poses need. Previews leave them out.
    var headroom = 0

    /// The frames for an animation. Every pet must have `sit`, which stands in for anything missing.
    func frames(_ name: AnimationName) -> [Sprite] {
        animations[name] ?? animations[.sit] ?? []
    }

    /// The size of every frame, in sprite pixels.
    var frameSize: (width: Int, height: Int) {
        let frame = frames(.sit)[0]
        return (frame.width, frame.height)
    }
}
