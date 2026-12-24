import SwiftUI

/// A cover in two colours: dithered to dots, and never quite still. It
/// breathes a little lighter and darker, and now and then a band of rows
/// slides aside and back; a new cover comes out of the dark. With Reduce
/// Motion, or while nothing plays, it stands.
struct DitheredCover: View {
    let url: URL?
    /// Music plays and the window is seen.
    var moving = true

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// `calm`: a cover whose dots would all change places with every
    /// breath; it stands, so it does not flicker.
    @State private var picture: (url: URL, grey: [Float], since: Date, calm: Bool)?
    /// The reveal has run, so a cover that stands needs no more frames.
    @State private var settled = false

    var body: some View {
        TimelineView(.animation(minimumInterval: Tuning.coverFrameSeconds, paused: settled && !(moving && !reduceMotion && picture?.calm != true))) { context in
            ZStack {
                Rectangle().strokeBorder(Theme.Mono.ink, lineWidth: Theme.Mono.rule)
                if let picture, picture.url == url,
                   let image = Dither.image(picture.grey, at: context.date, since: picture.since,
                                            moving: moving && !reduceMotion && !picture.calm, reveal: !reduceMotion) {
                    Image(decorative: image, scale: 1)
                        .interpolation(.none)
                        .resizable()
                }
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .task(id: url) {
            settled = false
            guard let url, let image = await ArtworkLoader.image(for: url.withoutBars), !Task.isCancelled else { return }
            let grey = Dither.grey(image)
            let restless = Dither.restlessness(grey)
            EventLog.write(String(format: "cover\t%.0f%% of the dots move with a breath%@", restless * 100,
                                  restless > Tuning.coverRestlessLimit ? ", it stands" : ""))
            picture = (url, grey, Date(), restless > Tuning.coverRestlessLimit)
            try? await Task.sleep(for: .seconds(Tuning.coverRevealSeconds + 0.1))
            if !Task.isCancelled { settled = true }
        }
        .accessibilityHidden(true)
    }
}

/// Atkinson dithering to pure black and white.
enum Dither {
    private static let side = Tuning.coverDots

    /// The picture as `side` by `side` greys, 0 to 255, with a little more
    /// contrast, so a flat cover does not turn into even noise.
    static func grey(_ image: CGImage) -> [Float] {
        var bytes = [UInt8](repeating: 0, count: side * side)
        bytes.withUnsafeMutableBytes { buffer in
            guard let context = CGContext(data: buffer.baseAddress, width: side, height: side, bitsPerComponent: 8,
                                          bytesPerRow: side, space: CGColorSpaceCreateDeviceGray(), bitmapInfo: 0) else { return }
            context.interpolationQuality = .high
            context.draw(image, in: CGRect(x: 0, y: 0, width: side, height: side))
        }
        let mean = Float(bytes.reduce(0) { $0 + Int($1) }) / Float(bytes.count)
        return bytes.map { min(255, max(0, (Float($0) - mean) * Tuning.coverContrast + mean)) }
    }

    /// One frame. `moving` adds the breath and the sliding band; `reveal`
    /// brings a new picture out of the dark.
    static func image(_ grey: [Float], at date: Date, since: Date, moving: Bool, reveal: Bool) -> CGImage? {
        guard grey.count == side * side else { return nil }
        let time = date.timeIntervalSinceReferenceDate
        var lift: Float = 0
        var band: (rows: Range<Int>, shift: Int)?
        if moving {
            lift = Tuning.coverBreath * Float(sin(time * 2 * .pi / Tuning.coverBreathSeconds))
            // One band for each stretch of time, at a row chosen from its number.
            let stretch = (time / Tuning.coverBandEverySeconds).rounded(.down)
            let into = (time - stretch * Tuning.coverBandEverySeconds) / Tuning.coverBandSeconds
            if into < 1 {
                var generator = SplitMix(seed: UInt64(stretch))
                let height = Int.random(in: Tuning.coverBandRows, using: &generator)
                let top = Int.random(in: 0..<(side - height), using: &generator)
                let direction: Float = Bool.random(using: &generator) ? 1 : -1
                let shift = Int((direction * Tuning.coverBandShift * Float(sin(into * .pi))).rounded())
                if shift != 0 { band = (top..<(top + height), shift) }
            }
        }
        if reveal {
            let shown = Float(min(1, max(0, date.timeIntervalSince(since) / Tuning.coverRevealSeconds)))
            lift -= 255 * (1 - shown) * (1 - shown)
        }

        let dots = dots(grey, lift: lift, band: band)
        guard let provider = CGDataProvider(data: Data(dots) as CFData) else { return nil }
        return CGImage(width: side, height: side, bitsPerComponent: 8, bitsPerPixel: 8, bytesPerRow: side,
                       space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGBitmapInfo(rawValue: 0), provider: provider,
                       decode: nil, shouldInterpolate: false, intent: .defaultIntent)
    }

    /// The share of the dots, 0 to 1, that change when the picture is lit
    /// a little more, as it is from one moment of a breath to the next. A photograph keeps most of them; a
    /// flat or finely patterned cover redraws nearly all, which the eye
    /// reads as flicker.
    static func restlessness(_ grey: [Float]) -> Float {
        guard grey.count == side * side else { return 0 }
        let light = dots(grey, lift: Tuning.coverRestlessStep, band: nil)
        let dark = dots(grey, lift: 0, band: nil)
        var changed = 0
        for index in 0..<light.count where light[index] != dark[index] { changed += 1 }
        return Float(changed) / Float(light.count)
    }

    private static func dots(_ grey: [Float], lift: Float, band: (rows: Range<Int>, shift: Int)?) -> [UInt8] {
        var work = [Float](repeating: 0, count: side * side)
        for y in 0..<side {
            let shift = band.map { $0.rows.contains(y) ? $0.shift : 0 } ?? 0
            for x in 0..<side {
                work[y * side + x] = grey[y * side + min(side - 1, max(0, x - shift))] + lift
            }
        }
        var dots = [UInt8](repeating: 0, count: side * side)
        for y in 0..<side {
            for x in 0..<side {
                let index = y * side + x
                let old = work[index]
                let new: Float = old < 128 ? 0 : 255
                dots[index] = new == 0 ? 0 : 255
                let error = (old - new) / 8
                if x + 1 < side { work[index + 1] += error }
                if x + 2 < side { work[index + 2] += error }
                if y + 1 < side {
                    if x > 0 { work[index + side - 1] += error }
                    work[index + side] += error
                    if x + 1 < side { work[index + side + 1] += error }
                }
                if y + 2 < side { work[index + 2 * side] += error }
            }
        }
        return dots
    }

    /// The same numbers for the same seed, so a band keeps its place while it shows.
    private struct SplitMix: RandomNumberGenerator {
        var state: UInt64
        init(seed: UInt64) { state = seed &+ 0x9E37_79B9_7F4A_7C15 }
        mutating func next() -> UInt64 {
            state &+= 0x9E37_79B9_7F4A_7C15
            var z = state
            z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
            z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
            return z ^ (z >> 31)
        }
    }
}
