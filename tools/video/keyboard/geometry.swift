// Homographies, the camera, and where a flat sprite on the keyboard lands in a frame.
//
// The keyboard is a plane measured in key units: one key pitch (19 mm) each way. u runs along the rows to the right,
// v towards the person typing, from the function row at about 0 to the space bar row at about 5, and z up out of
// the keys. Frame pixels have y pointing down.

import Foundation

typealias Vector = [Double]
/// A 3x3 matrix, row by row.
typealias Matrix = [Double]

func apply(_ h: Matrix, _ p: (Double, Double)) -> (Double, Double) {
    let w = h[6] * p.0 + h[7] * p.1 + h[8]
    return ((h[0] * p.0 + h[1] * p.1 + h[2]) / w, (h[3] * p.0 + h[4] * p.1 + h[5]) / w)
}

func multiply(_ a: Matrix, _ b: Matrix) -> Matrix {
    var out = [Double](repeating: 0, count: 9)
    for r in 0..<3 {
        for c in 0..<3 {
            var sum = 0.0
            for k in 0..<3 { sum += a[r * 3 + k] * b[k * 3 + c] }
            out[r * 3 + c] = sum
        }
    }
    return out
}

func inverse(_ m: Matrix) -> Matrix {
    let det =
        m[0] * (m[4] * m[8] - m[5] * m[7]) - m[1] * (m[3] * m[8] - m[5] * m[6]) + m[2] * (m[3] * m[7] - m[4] * m[6])
    return [
        (m[4] * m[8] - m[5] * m[7]) / det, (m[2] * m[7] - m[1] * m[8]) / det, (m[1] * m[5] - m[2] * m[4]) / det,
        (m[5] * m[6] - m[3] * m[8]) / det, (m[0] * m[8] - m[2] * m[6]) / det, (m[2] * m[3] - m[0] * m[5]) / det,
        (m[3] * m[7] - m[4] * m[6]) / det, (m[1] * m[6] - m[0] * m[7]) / det, (m[0] * m[4] - m[1] * m[3]) / det,
    ]
}

/// Solves a x = b by Gaussian elimination with partial pivoting.
func solve(_ a: [[Double]], _ b: [Double]) -> [Double] {
    let n = b.count
    var m = a.enumerated().map { $0.element + [b[$0.offset]] }
    for c in 0..<n {
        let p = (c..<n).max { abs(m[$0][c]) < abs(m[$1][c]) }!
        m.swapAt(c, p)
        for r in 0..<n where r != c {
            let f = m[r][c] / m[c][c]
            for k in c...n { m[r][k] -= f * m[c][k] }
        }
    }
    return (0..<n).map { m[$0][n] / m[$0][$0] }
}

/// The homography from `from` to `to`, least squares over 4 or more pairs. Both sides are normalised first, so
/// pixels and key units fit equally well.
func homography(_ from: [(Double, Double)], _ to: [(Double, Double)]) -> Matrix {
    func normaliser(_ points: [(Double, Double)]) -> Matrix {
        let n = Double(points.count)
        let mx = points.reduce(0) { $0 + $1.0 } / n
        let my = points.reduce(0) { $0 + $1.1 } / n
        let spread = points.reduce(0) { $0 + hypot($1.0 - mx, $1.1 - my) } / n
        let s = spread > 0 ? 2.0.squareRoot() / spread : 1
        return [s, 0, -s * mx, 0, s, -s * my, 0, 0, 1]
    }
    let nf = normaliser(from)
    let nt = normaliser(to)
    var ata = [[Double]](repeating: [Double](repeating: 0, count: 8), count: 8)
    var atb = [Double](repeating: 0, count: 8)
    for (f, t) in zip(from, to) {
        let (u, v) = apply(nf, f)
        let (x, y) = apply(nt, t)
        for (row, rhs) in [([u, v, 1, 0, 0, 0, -u * x, -v * x], x), ([0, 0, 0, u, v, 1, -u * y, -v * y], y)] {
            for i in 0..<8 {
                atb[i] += row[i] * rhs
                for j in 0..<8 { ata[i][j] += row[i] * row[j] }
            }
        }
    }
    let h = solve(ata, atb) + [1]
    return multiply(multiply(inverse(nt), h), nf)
}

func dot(_ a: Vector, _ b: Vector) -> Double { zip(a, b).reduce(0) { $0 + $1.0 * $1.1 } }
func cross(_ a: Vector, _ b: Vector) -> Vector {
    [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]]
}
func length(_ a: Vector) -> Double { dot(a, a).squareRoot() }
func unit(_ a: Vector) -> Vector { a.map { $0 / length(a) } }
func plus(_ a: Vector, _ b: Vector) -> Vector { zip(a, b).map { $0 + $1 } }
func scaled(_ a: Vector, _ s: Double) -> Vector { a.map { $0 * s } }

// MARK: - The camera

/// A pinhole camera with square pixels and its centre in the middle of the frame.
struct Lens {
    let focal: Double
    let width: Double
    let height: Double
    var cx: Double { width / 2 }
    var cy: Double { height / 2 }

    func project(_ p: Vector) -> (Double, Double) { (focal * p[0] / p[2] + cx, focal * p[1] / p[2] + cy) }

    /// The focal length that makes the keyboard's axes square in every view, least squares over all of them, or
    /// nil when the views cannot tell (a keyboard seen straight on, or with its rows level and centred).
    static func focal(from homographies: [Matrix], width: Double, height: Double) -> Double? {
        var saa = 0.0
        var sab = 0.0
        for h in homographies {
            // Columns of the homography with the frame centre moved to the origin.
            let c = multiply([1, 0, -width / 2, 0, 1, -height / 2, 0, 0, 1], h)
            let h1 = [c[0], c[3], c[6]]
            let h2 = [c[1], c[4], c[7]]
            let size = (dot(h1, h1) + dot(h2, h2)).squareRoot()
            let (a, b) = (h1.map { $0 / size }, h2.map { $0 / size })
            // a^T W b = 0 and a^T W a = b^T W b, with W = diag(w, w, 1) and w = 1 / focal^2.
            let pairs = [
                (a[0] * b[0] + a[1] * b[1], a[2] * b[2]),
                (a[0] * a[0] + a[1] * a[1] - b[0] * b[0] - b[1] * b[1], a[2] * a[2] - b[2] * b[2]),
            ]
            for (x, y) in pairs {
                saa += x * x
                sab += x * y
            }
        }
        guard saa > 0 else { return nil }
        let w = -sab / saa
        guard w > 0 else { return nil }
        let focal = 1 / w.squareRoot()
        let long = max(width, height)
        return focal > 0.4 * long && focal < 5 * long ? focal : nil
    }

    /// A phone's main camera, 26 mm in 35 mm terms, for when nothing better is known.
    static func guess(width: Double, height: Double, mm35: Double = 26) -> Double {
        mm35 / 43.27 * hypot(width, height)
    }
}

/// Where the keyboard is, seen from the camera: its axes and its origin in camera space.
struct Pose {
    let lens: Lens
    /// Along the rows, towards the user, and up out of the keys: one key unit long each.
    let right: Vector
    let toward: Vector
    let up: Vector
    let origin: Vector

    /// From the homography that takes key units to frame pixels.
    init(homography h: Matrix, lens: Lens) {
        self.lens = lens
        let k = [1 / lens.focal, 0, -lens.cx / lens.focal, 0, 1 / lens.focal, -lens.cy / lens.focal, 0, 0, 1]
        let m = multiply(k, h)
        var r1 = [m[0], m[3], m[6]]
        var r2 = [m[1], m[4], m[7]]
        var t = [m[2], m[5], m[8]]
        var s = 2 / (length(r1) + length(r2))
        if t[2] * s < 0 { s = -s }
        r1 = scaled(r1, s)
        r2 = scaled(r2, s)
        t = scaled(t, s)
        // The nearest true rotation: the two axes square to each other, each a unit long.
        let a = unit(r1)
        let b = unit(r2)
        let mid = unit(plus(a, b))
        let other = unit(plus(a, scaled(b, -1)))
        right = unit(plus(mid, other))
        toward = unit(plus(mid, scaled(other, -1)))
        var z = cross(right, toward)
        // Up must move a point near the user up the frame.
        let near = plus(t, scaled(toward, 3))
        if lens.project(plus(near, z)).1 > lens.project(near).1 { z = scaled(z, -1) }
        up = z
        origin = t
    }

    func point(_ u: Double, _ v: Double, _ z: Double = 0) -> Vector {
        plus(plus(plus(origin, scaled(right, u)), scaled(toward, v)), scaled(up, z))
    }

    func project(_ u: Double, _ v: Double, _ z: Double = 0) -> (Double, Double) { lens.project(point(u, v, z)) }

    /// Keyboard coordinates of a camera point.
    func keys(_ p: Vector) -> (u: Double, v: Double, z: Double) {
        let q = plus(p, scaled(origin, -1))
        return (dot(q, right), dot(q, toward), dot(q, up))
    }

    /// The homography from key units to frame pixels, rebuilt from the pose so it agrees with `project`.
    var keysToFrame: Matrix {
        let f = lens.focal
        let k: Matrix = [f, 0, lens.cx, 0, f, lens.cy, 0, 0, 1]
        return multiply(
            k, [right[0], toward[0], origin[0], right[1], toward[1], origin[1], right[2], toward[2], origin[2]])
    }
}

/// Which way a flat sprite faces.
enum Facing: String {
    /// Parallel to the screen, as if it stepped straight out of it.
    case screen
    /// Turned about the up axis to face the camera, still leaning back like the screen.
    case camera
}

/// A sprite drawn on a flat card standing on the keys.
struct Card {
    let pose: Pose
    /// Key units per sprite pixel.
    let scale: Double
    /// The sprite pixel row the card stands on, and the middle column.
    let footRow: Double
    let middleColumn: Double
    let foot: Vector
    let across: Vector
    let rising: Vector

    /// - Parameters:
    ///   - at: where the middle of the feet stand, in key units.
    ///   - lift: how far above the keys the feet are, for a hop.
    ///   - tilt: how far back the screen leans from upright, in degrees.
    init(
        pose: Pose, at: (u: Double, v: Double), height: Double, spriteSize: Int, footRow: Double, lift: Double = 0,
        tilt: Double, facing: Facing
    ) {
        self.pose = pose
        scale = height / Double(spriteSize)
        self.footRow = footRow
        middleColumn = Double(spriteSize) / 2
        foot = pose.point(at.u, at.v, lift)
        var front = pose.toward
        if facing == .camera {
            // Towards the camera, along the keys.
            let back = scaled(foot, -1)
            let flat = plus(back, scaled(pose.up, -dot(back, pose.up)))
            if length(flat) > 1e-6 { front = unit(flat) }
        }
        // u, v and z are left-handed (v points at the user), so up x front runs along the rows to the right.
        across = unit(cross(pose.up, front))
        let t = tilt * .pi / 180
        rising = plus(scaled(pose.up, cos(t)), scaled(front, -sin(t)))
    }

    /// Camera point of sprite pixel (x, y), y pointing down the sprite.
    func point(_ x: Double, _ y: Double) -> Vector {
        plus(plus(foot, scaled(across, (x - middleColumn) * scale)), scaled(rising, (footRow - y) * scale))
    }

    /// The homography from sprite pixels to frame pixels.
    var spriteToFrame: Matrix {
        let f = pose.lens.focal
        let k: Matrix = [f, 0, pose.lens.cx, 0, f, pose.lens.cy, 0, 0, 1]
        let o = point(0, 0)
        let ax = scaled(across, scale)
        let ay = scaled(rising, -scale)
        return multiply(k, [ax[0], ay[0], o[0], ax[1], ay[1], o[1], ax[2], ay[2], o[2]])
    }

    /// The homography from sprite pixels to where their shadow falls on the keys, for a light behind and above
    /// that throws each point `forward` key units towards the user and `sideways` along the rows per unit of height.
    func shadowToFrame(forward: Double, sideways: Double) -> Matrix {
        // Sprite pixel -> keyboard (u, v, z) is affine, so the shadow's (u + z s, v + z f) is too.
        func flat(_ x: Double, _ y: Double) -> (Double, Double) {
            let k = pose.keys(point(x, y))
            return (k.u + k.z * sideways, k.v + k.z * forward)
        }
        let o = flat(0, 0)
        let ex = flat(1, 0)
        let ey = flat(0, 1)
        let affine: Matrix = [ex.0 - o.0, ey.0 - o.0, o.0, ex.1 - o.1, ey.1 - o.1, o.1, 0, 0, 1]
        return multiply(pose.keysToFrame, affine)
    }
}
