import SwiftUI
import Lottie

/// A short burst of sparkles, played once with Lottie. The animation is built here in code
/// (no asset file): eight little stars fly out from the middle, grow, then fade away.
struct SparkleBurst: View {
    var body: some View {
        if let animation = Self.animation {
            LottieView(animation: animation)
                .playbackMode(.playing(.fromProgress(0, toProgress: 1, loopMode: .playOnce)))
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
    }

    static let animation: LottieAnimation? = {
        guard let data = json.data(using: .utf8) else { return nil }
        return try? LottieAnimation.from(data: data)
    }()

    private static let colors: [[Double]] = [
        [1.0, 0.82, 0.2, 1], [1.0, 0.45, 0.65, 1], [0.35, 0.65, 1.0, 1], [0.55, 0.85, 0.4, 1],
        [0.7, 0.5, 1.0, 1], [1.0, 0.6, 0.2, 1], [1.0, 0.82, 0.2, 1], [0.35, 0.65, 1.0, 1],
    ]

    /// A ring of eight stars flying out together.
    private struct Ring {
        /// How far from the middle the stars end up.
        let radius: Double
        /// The frame the ring sets off on.
        let start: Int
        /// The stars' outer radius.
        let size: Double
        /// Turns the ring so its stars sit between another ring's.
        let angleOffset: Double
        /// Shifts which colors the ring uses, so neighbors in the two rings differ.
        let colorShift: Int
    }

    /// A big outer ring, then a smaller one a moment later, its stars in the gaps of the first.
    private static let rings = [
        Ring(radius: 130, start: 0, size: 17, angleOffset: 0, colorShift: 0),
        Ring(radius: 78, start: 7, size: 10, angleOffset: 0.5, colorShift: 3),
    ]

    /// One star layer: it starts at the center and ends `ring.radius` units away at its angle.
    private static func layer(index: Int, ring: Ring, layerIndex: Int) -> String {
        let angle = (Double(index) + ring.angleOffset) / 8 * 2 * .pi
        let endX = 150 + cos(angle) * ring.radius
        let endY = 150 + sin(angle) * ring.radius
        let color = colors[(index + ring.colorShift) % colors.count]
        let start = ring.start
        let spin = index.isMultiple(of: 2) ? 180 : -180
        return """
        {"ddd":0,"ind":\(layerIndex + 1),"ty":4,"nm":"star\(layerIndex)","sr":1,"ks":{
        "o":{"a":1,"k":[{"t":\(start),"s":[0],"i":{"x":[0.4],"y":[1]},"o":{"x":[0.6],"y":[0]}},{"t":\(start + 8),"s":[100],"i":{"x":[0.4],"y":[1]},"o":{"x":[0.6],"y":[0]}},{"t":40,"s":[100],"i":{"x":[0.4],"y":[1]},"o":{"x":[0.6],"y":[0]}},{"t":60,"s":[0]}]},
        "r":{"a":1,"k":[{"t":\(start),"s":[0],"i":{"x":[0.4],"y":[1]},"o":{"x":[0.6],"y":[0]}},{"t":60,"s":[\(spin)]}]},
        "p":{"a":1,"k":[{"t":\(start),"s":[150,150,0],"i":{"x":0.2,"y":1},"o":{"x":0.4,"y":0}},{"t":60,"s":[\(endX),\(endY),0]}]},
        "a":{"a":0,"k":[0,0,0]},
        "s":{"a":1,"k":[{"t":\(start),"s":[20,20,100],"i":{"x":[0.4,0.4,0.4],"y":[1,1,1]},"o":{"x":[0.6,0.6,0.6],"y":[0,0,0]}},{"t":\(start + 18),"s":[110,110,100],"i":{"x":[0.4,0.4,0.4],"y":[1,1,1]},"o":{"x":[0.6,0.6,0.6],"y":[0,0,0]}},{"t":60,"s":[40,40,100]}]}},
        "ao":0,"shapes":[{"ty":"sr","sy":1,"d":1,"pt":{"a":0,"k":4},"p":{"a":0,"k":[0,0]},"r":{"a":0,"k":0},"ir":{"a":0,"k":\(ring.size * 0.3)},"is":{"a":0,"k":0},"or":{"a":0,"k":\(ring.size)},"os":{"a":0,"k":0},"nm":"Star"},
        {"ty":"fl","c":{"a":0,"k":\(color)},"o":{"a":0,"k":100},"r":1,"nm":"Fill"}],
        "ip":0,"op":60,"st":0,"bm":0}
        """
    }

    private static var layers: [String] {
        rings.enumerated().flatMap { ringIndex, ring in
            (0..<8).map { layer(index: $0, ring: ring, layerIndex: ringIndex * 8 + $0) }
        }
    }

    private static let json: String = """
    {"v":"5.7.0","fr":30,"ip":0,"op":60,"w":300,"h":300,"nm":"sparkles","ddd":0,"assets":[],
    "layers":[\(layers.joined(separator: ","))]}
    """
}
