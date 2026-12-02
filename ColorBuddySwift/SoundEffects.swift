import AVFoundation
import SwiftUI

/// Short cheerful sounds, synthesized in code so the app ships no audio files.
/// Uses the ambient category, so the ring/silent switch mutes them and other audio keeps playing.
@MainActor
final class SoundEffects {
    enum Sound {
        /// A finished picture: a rising four-note chime.
        case celebration
        /// A bucket fill: a soft pop, at one of a few pitches so repeated fills don't sound identical.
        case fill
        /// A bucket fill with a color: a xylophone note picked by the color, so coloring plays a tune.
        case note(Int)
        /// A stamp landing: a little upward boing.
        case stamp
        case undo
        case redo
    }

    static let shared = SoundEffects()

    /// UserDefaults key for the sound toggle. Sounds are off until a grown-up turns them on in Settings.
    nonisolated static let enabledKey = "ColorBuddySwift.soundEnabled"

    /// Nonisolated: Talking Pictures (VoiceNotes, not on the main actor) checks it before playing.
    nonisolated static var isEnabled: Bool {
        UserDefaults.standard.object(forKey: enabledKey) as? Bool ?? false
    }

    /// Does the audio work off the main thread: activating the audio session can block for a moment,
    /// and the first sound comes right when an artist taps to fill.
    private let player = SoundPlayer()

    /// C major pentatonic from C5 to E6: whatever order colors come in, the notes sound good together.
    nonisolated static let notePitches: [Double] = [523.25, 587.33, 659.25, 783.99, 880.0, 1046.5, 1174.66, 1318.51]

    /// The note for a paint string ("#RRGGBB", "<effect>:#RRGGBB" or "rainbow"): colors go up the scale
    /// around the color wheel, red lowest and pink highest; grays, black and white go by brightness.
    static func noteIndex(forPaint paint: String) -> Int {
        let count = notePitches.count
        guard paint != "rainbow" else { return Int.random(in: 0..<count) }
        let hex = paint.split(separator: ":").last.map(String.init) ?? paint
        guard let color = Color(hex: hex) else { return count / 2 }
        var hue: CGFloat = 0, saturation: CGFloat = 0, brightness: CGFloat = 0, alpha: CGFloat = 0
        UIColor(color).getHue(&hue, saturation: &saturation, brightness: &brightness, alpha: &alpha)
        if saturation < 0.15 {
            return min(count - 1, max(0, Int(brightness * CGFloat(count))))
        }
        // Where each color family ends on the hue wheel: red, orange, yellow, green, teal, blue, purple, pink.
        // Warm colors sit close together on the wheel, so equal slices would give them all the same note.
        let bandEnds: [CGFloat] = [0.035, 0.105, 0.19, 0.44, 0.54, 0.70, 0.84]
        return bandEnds.firstIndex { hue < $0 } ?? count - 1
    }

    private init() { }

    func play(_ sound: Sound) {
        guard Self.isEnabled else { return }
        player.play(sound)
    }

    /// Kept for the celebration screen.
    func playCelebration() {
        play(.celebration)
    }

    /// UserDefaults key for the grown-ups' background music switch. Off until someone turns it on.
    static let musicKey = "ColorBuddySwift.backgroundMusic"

    static var isMusicEnabled: Bool {
        UserDefaults.standard.bool(forKey: musicKey)
    }

    /// UserDefaults key for which tune plays.
    static let tuneKey = "ColorBuddySwift.backgroundTune"

    /// UserDefaults key for playing the lullaby instead, from 7 in the evening to 6 in the morning. Off until turned on.
    static let eveningLullabyKey = "ColorBuddySwift.eveningLullaby"

    static var tune: MusicTune {
        if UserDefaults.standard.bool(forKey: eveningLullabyKey), Evening.isEvening() { return .lullaby }
        return UserDefaults.standard.string(forKey: tuneKey).flatMap(MusicTune.init(rawValue:)) ?? .gentle
    }

    /// UserDefaults key for how loud the background tune is.
    static let musicVolumeKey = "ColorBuddySwift.backgroundMusicVolume"

    static var musicVolume: MusicVolume {
        UserDefaults.standard.string(forKey: musicVolumeKey).flatMap(MusicVolume.init(rawValue:)) ?? .normal
    }

    /// Starts or stops the quiet looping tune for the coloring screen. Playing needs both sound switches on.
    /// Called again after the tune changes, it switches to the new one.
    func setMusicPlaying(_ playing: Bool) {
        player.setMusic(playing && Self.isEnabled && Self.isMusicEnabled ? Self.tune : nil, volume: Self.musicVolume)
    }
}

/// A light tap felt when a part fills or a stamp lands (iPhone; iPads have no vibration motor).
/// Grown-ups can turn it off; it doesn't depend on the sound switch.
@MainActor
enum PaintHaptics {
    static let enabledKey = "ColorBuddySwift.paintHaptics"

    private static let light = UIImpactFeedbackGenerator(style: .light)
    private static let soft = UIImpactFeedbackGenerator(style: .soft)
    /// Fills in a quick drag or a magic fill come close together; one tap per short moment is plenty.
    private static var lastTap = Date.distantPast

    static func tap(stamp: Bool) {
        guard UserDefaults.standard.object(forKey: enabledKey) as? Bool ?? true else { return }
        let now = Date.now
        guard now.timeIntervalSince(lastTap) > 0.06 else { return }
        lastTap = now
        (stamp ? soft : light).impactOccurred(intensity: stamp ? 0.8 : 0.6)
    }
}

/// The background tunes a grown-up can pick from. All are made on the device; none are recordings.
enum MusicTune: String, CaseIterable, Identifiable {
    case gentle
    case bouncy
    case twinkle
    case lullaby
    case sunny
    case rain
    case waltz
    case birthday

    var id: String { rawValue }

    var title: String {
        switch self {
        case .gentle: String(localized: "Gentle")
        case .bouncy: String(localized: "Bouncy")
        case .twinkle: String(localized: "Music Box")
        case .lullaby: String(localized: "Lullaby")
        case .sunny: String(localized: "Sunny Day")
        case .rain: String(localized: "Rainy Day")
        case .waltz: String(localized: "Merry-Go-Round")
        case .birthday: String(localized: "Birthday")
        }
    }
}

/// How loud the background tune plays, for a grown-up to pick.
enum MusicVolume: String, CaseIterable, Identifiable {
    case quiet
    case normal
    case loud

    var id: String { rawValue }

    var title: String {
        switch self {
        case .quiet: String(localized: "Quiet")
        case .normal: String(localized: "Normal")
        case .loud: String(localized: "Loud")
        }
    }

    /// The player's volume; "normal" is what the tune always used.
    var level: Float {
        switch self {
        case .quiet: 0.18
        case .normal: 0.35
        case .loud: 0.6
        }
    }
}

/// The engine, the sounds it has made, and everything that touches them, all on one serial queue.
private final class SoundPlayer: @unchecked Sendable {
    private let queue = DispatchQueue(label: "ColorBuddySwift.sounds", qos: .userInteractive)
    private let engine = AVAudioEngine()
    private let player = AVAudioPlayerNode()
    /// The background tune has its own player, so effects interrupting each other never cut it off.
    private let musicPlayer = AVAudioPlayerNode()
    /// The tune playing now, if any.
    private var musicPlaying: MusicTune?
    private let format = AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 1)!
    private var buffers: [String: AVAudioPCMBuffer] = [:]
    private var sessionConfigured = false

    /// Pentatonic pitches for fills, so any sequence of pops sounds pleasant.
    private let fillPitches: [Double] = [523.25, 587.33, 659.25, 783.99, 880.0]

    init() {
        engine.attach(player)
        engine.connect(player, to: engine.mainMixerNode, format: format)
        engine.attach(musicPlayer)
        engine.connect(musicPlayer, to: engine.mainMixerNode, format: format)
        musicPlayer.volume = 0.35
    }

    func setMusic(_ tune: MusicTune?, volume: MusicVolume) {
        queue.async { [self] in
            musicPlayer.volume = volume.level
            if let tune {
                // Also restarts the tune after an interruption or a trip to the background stopped the engine.
                guard prepareEngine(), !(musicPlaying == tune && musicPlayer.isPlaying),
                      let buffer = cached("music-\(tune.rawValue)", make: { makeMusic(tune) }) else { return }
                musicPlayer.stop()
                musicPlayer.scheduleBuffer(buffer, at: nil, options: .loops)
                musicPlayer.play()
                musicPlaying = tune
            } else if musicPlaying != nil {
                musicPlayer.stop()
                musicPlaying = nil
            }
        }
    }

    func play(_ sound: SoundEffects.Sound) {
        queue.async { [self] in
            playNow(sound)
        }
    }

    private func playNow(_ sound: SoundEffects.Sound) {
        guard prepareEngine() else { return }

        let buffer: AVAudioPCMBuffer?
        switch sound {
        case .celebration:
            buffer = cached("celebration") { makeChime() }
        case .fill:
            let pitch = fillPitches.randomElement() ?? 659.25
            buffer = cached("fill-\(pitch)") {
                makeGlide(from: pitch, to: pitch * 0.62, glide: 0.08, decay: 0.05, length: 0.18, volume: 0.22)
            }
        case .note(let index):
            let pitches = SoundEffects.notePitches
            let pitch = pitches[min(max(index, 0), pitches.count - 1)]
            buffer = cached("note-\(pitch)") { makeBell(frequency: pitch) }
        case .stamp:
            buffer = cached("stamp") { makeGlide(from: 300, to: 560, glide: 0.12, decay: 0.09, length: 0.26, volume: 0.24) }
        case .undo:
            buffer = cached("undo") { makeGlide(from: 720, to: 360, glide: 0.14, decay: 0.07, length: 0.2, volume: 0.14) }
        case .redo:
            buffer = cached("redo") { makeGlide(from: 360, to: 720, glide: 0.14, decay: 0.07, length: 0.2, volume: 0.14) }
        }
        guard let buffer else { return }

        // A new sound cuts off the last one, so quick taps stay snappy instead of piling up.
        player.scheduleBuffer(buffer, at: nil, options: .interrupts)
        player.play()
    }

    private func prepareEngine() -> Bool {
        do {
            let session = AVAudioSession.sharedInstance()
            if !sessionConfigured {
                try session.setCategory(.ambient)
                sessionConfigured = true
            }
            // The engine stops on interruptions and route changes; start it again when needed.
            if !engine.isRunning {
                try session.setActive(true)
                try engine.start()
            }
            return true
        } catch {
            return false
        }
    }

    private func cached(_ key: String, make: () -> AVAudioPCMBuffer?) -> AVAudioPCMBuffer? {
        if let buffer = buffers[key] {
            return buffer
        }
        let buffer = make()
        buffers[key] = buffer
        return buffer
    }

    private func makeBuffer(length: Double, fill: (_ index: Int, _ time: Double) -> Double) -> AVAudioPCMBuffer? {
        let rate = format.sampleRate
        let frameCount = AVAudioFrameCount(length * rate)
        guard
            let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount),
            let samples = buffer.floatChannelData?[0]
        else {
            return nil
        }
        buffer.frameLength = frameCount
        for index in 0..<Int(frameCount) {
            samples[index] = Float(fill(index, Double(index) / rate))
        }
        return buffer
    }

    /// C5, E5, G5, C6, each a little after the last, with a bell-like fade.
    private func makeChime() -> AVAudioPCMBuffer? {
        let notes: [(start: Double, frequency: Double)] = [(0, 523.25), (0.09, 659.25), (0.18, 783.99), (0.27, 1046.5)]
        return makeBuffer(length: 1.2) { _, time in
            var value = 0.0
            for note in notes where time >= note.start {
                let local = time - note.start
                let envelope = min(1, local / 0.006) * exp(-local / 0.22)
                let phase = 2 * Double.pi * note.frequency * local
                value += envelope * (sin(phase) + 0.25 * sin(2 * phase))
            }
            return value * 0.2
        }
    }

    private typealias MusicNote = (start: Double, frequency: Double, volume: Double, decay: Double)

    /// A tune's notes and length. Each loops without a seam: the last notes have faded before it starts again.
    private func score(for tune: MusicTune) -> (notes: [MusicNote], length: Double, brightness: Double) {
        let pitches = SoundEffects.notePitches
        var notes: [MusicNote] = []
        switch tune {
        case .gentle:
            // A slow, soft pentatonic tune over a gentle bass, 9.6 seconds long.
            // Scale steps on C major pentatonic (0 = C5); nil is a rest.
            let beat = 0.6
            let melody: [Int?] = [0, 2, 4, nil, 3, 2, 0, nil, 1, 2, 3, 4, 2, nil, 0, nil]
            for (index, step) in melody.enumerated() {
                if let step { notes.append((Double(index) * beat, pitches[step], 0.5, 0.5)) }
            }
            for (index, frequency) in [130.81, 98.0, 110.0, 98.0].enumerated() {
                notes.append((Double(index) * beat * 4, frequency, 0.35, 0.9))
            }
            return (notes, Double(melody.count) * beat, 0.15)
        case .bouncy:
            // Quicker and playful, with short plucked notes, about 10 seconds long.
            let beat = 0.32
            let melody: [Int?] = [0, 2, 4, 2, 5, 4, 2, nil, 1, 3, 5, 3, 4, 2, 0, nil,
                                  0, 2, 4, 7, 6, 4, 5, nil, 4, 2, 3, 1, 0, nil, nil, nil]
            for (index, step) in melody.enumerated() {
                if let step { notes.append((Double(index) * beat, pitches[step], 0.45, 0.22)) }
            }
            for (index, frequency) in [130.81, 98.0, 110.0, 98.0, 130.81, 110.0, 98.0, 130.81].enumerated() {
                notes.append((Double(index) * beat * 4, frequency, 0.3, 0.4))
            }
            return (notes, Double(melody.count) * beat, 0.3)
        case .twinkle:
            // "Twinkle, Twinkle, Little Star" (a traditional tune) on a music box, 8 seconds long.
            let (c, d, e, f, g, a) = (523.25, 587.33, 659.25, 698.46, 783.99, 880.0)
            let beat = 0.5
            let melody: [Double?] = [c, c, g, g, a, a, g, nil, f, f, e, e, d, d, c, nil]
            for (index, frequency) in melody.enumerated() {
                if let frequency { notes.append((Double(index) * beat, frequency, 0.45, 0.6)) }
            }
            for (index, frequency) in [130.81, 174.61, 130.81, 98.0].enumerated() {
                notes.append((Double(index) * beat * 4, frequency, 0.3, 0.8))
            }
            return (notes, Double(melody.count) * beat, 0.45)
        case .lullaby:
            // A slow rocking tune in threes over a deep, long bass, 14.4 seconds long.
            // Scale steps on C major pentatonic (0 = C5); nil is a rest. Four bars of three beats, twice.
            let beat = 0.8
            let melody: [Int?] = [2, nil, 1, 0, nil, nil, 1, nil, 2, 3, nil, nil,
                                  4, nil, 3, 2, nil, 1, 0, nil, nil, 0, nil, nil]
            for (index, step) in melody.enumerated() {
                if let step { notes.append((Double(index) * beat, pitches[step], 0.45, 0.9)) }
            }
            // One low note at the start of every bar of three.
            for (bar, frequency) in [130.81, 98.0, 110.0, 130.81, 130.81, 98.0, 110.0, 98.0].enumerated() {
                notes.append((Double(bar) * beat * 3, frequency, 0.3, 1.2))
            }
            return (notes, Double(melody.count) * beat, 0.1)
        case .sunny:
            // A bright, skipping tune with a walking bass, 12.8 seconds long.
            // Scale steps on C major pentatonic (0 = C5); nil is a rest.
            let beat = 0.4
            let melody: [Int?] = [4, 4, 3, 4, 5, nil, 4, nil, 3, 3, 2, 3, 4, nil, 2, nil,
                                  0, 2, 4, 2, 3, nil, 1, nil, 2, 3, 4, 5, 4, nil, 0, nil]
            for (index, step) in melody.enumerated() {
                if let step { notes.append((Double(index) * beat, pitches[step], 0.4, 0.3)) }
            }
            // A bass note on every other beat, walking up and back down.
            for (index, frequency) in [130.81, 146.83, 164.81, 146.83, 130.81, 146.83, 164.81, 196.0].enumerated() {
                notes.append((Double(index) * beat * 4, frequency, 0.3, 0.5))
                notes.append((Double(index) * beat * 4 + beat * 2, frequency * 1.5, 0.2, 0.4))
            }
            return (notes, Double(melody.count) * beat, 0.25)
        case .rain:
            // Soft, sparse notes falling like drops over a low hum, 12 seconds long.
            // Scale steps on C major pentatonic (0 = C5); nil is a rest.
            let beat = 0.5
            let melody: [Int?] = [5, nil, nil, 4, nil, 2, nil, nil, 3, nil, 1, nil,
                                  4, nil, nil, 2, nil, 0, nil, nil, 1, nil, nil, nil]
            for (index, step) in melody.enumerated() {
                if let step { notes.append((Double(index) * beat, pitches[step], 0.4, 0.35)) }
            }
            for (index, frequency) in [110.0, 130.81, 98.0, 110.0].enumerated() {
                notes.append((Double(index) * beat * 6, frequency, 0.3, 1.1))
            }
            return (notes, Double(melody.count) * beat, 0.35)
        case .waltz:
            // A lilting waltz in threes with an oom-pah-pah bass, like a merry-go-round, 8.4 seconds long.
            // Scale steps on C major pentatonic (0 = C5); nil is a rest.
            let beat = 0.35
            let melody: [Int?] = [4, nil, nil, 4, nil, 2, 3, nil, nil, 3, nil, 1,
                                  2, nil, nil, 2, nil, 0, 1, nil, 2, 3, nil, nil]
            for (index, step) in melody.enumerated() {
                if let step { notes.append((Double(index) * beat, pitches[step], 0.45, 0.3)) }
            }
            for (bar, frequency) in [130.81, 130.81, 98.0, 98.0, 110.0, 110.0, 98.0, 130.81].enumerated() {
                let start = Double(bar) * beat * 3
                notes.append((start, frequency, 0.3, 0.5))
                notes.append((start + beat, frequency * 1.5, 0.15, 0.3))
                notes.append((start + beat * 2, frequency * 1.5, 0.15, 0.3))
            }
            return (notes, Double(melody.count) * beat, 0.3)
        case .birthday:
            // The traditional birthday song (in the public domain), in threes, 12 seconds long.
            let (c, d, e, f, g, a, bFlat, high) = (523.25, 587.33, 659.25, 698.46, 783.99, 880.0, 932.33, 1046.5)
            let beat = 0.5
            // (pitch, beats long); each bar is three beats.
            let song: [(Double, Double)] = [
                (c, 0.75), (c, 0.25), (d, 1), (c, 1), (f, 1), (e, 2),
                (c, 0.75), (c, 0.25), (d, 1), (c, 1), (g, 1), (f, 2),
                (high, 0.75), (high, 0.25), (a, 1), (f, 1), (e, 1), (d, 2),
                (bFlat, 0.75), (bFlat, 0.25), (a, 1), (f, 1), (g, 1), (f, 2),
            ]
            var position = 0.0
            for (frequency, length) in song {
                notes.append((position * beat, frequency, 0.45, 0.45))
                position += length
            }
            for (bar, frequency) in [130.81, 130.81, 130.81, 98.0, 174.61, 130.81, 174.61, 174.61].enumerated() {
                notes.append((Double(bar) * beat * 3, frequency, 0.3, 0.6))
            }
            return (notes, position * beat, 0.3)
        }
    }

    private func makeMusic(_ tune: MusicTune) -> AVAudioPCMBuffer? {
        let (notes, length, brightness) = score(for: tune)
        return makeBuffer(length: length) { _, time in
            var value = 0.0
            for note in notes where time >= note.start && time < note.start + 2.2 {
                let local = time - note.start
                let envelope = min(1, local / 0.02) * exp(-local / note.decay)
                let phase = 2 * Double.pi * note.frequency * local
                // The octave above gives the music box its sparkle; the gentle tune keeps it low.
                value += note.volume * envelope * (sin(phase) + brightness * sin(2 * phase))
            }
            // A short fade at both ends keeps the loop from clicking.
            let edge = min(1, time / 0.05, (length - time) / 0.05)
            return value * 0.18 * edge
        }
    }

    /// A wooden xylophone bar: the note plus a quickly fading bright overtone.
    private func makeBell(frequency: Double) -> AVAudioPCMBuffer? {
        makeBuffer(length: 0.6) { _, time in
            let attack = min(1, time / 0.003)
            let phase = 2 * Double.pi * frequency * time
            let body = sin(phase) * exp(-time / 0.22)
            let overtone = 0.35 * sin(4 * phase) * exp(-time / 0.05)
            return attack * (body + overtone) * 0.22
        }
    }

    /// One tone sliding from one pitch to another, with a quick attack and an exponential fade.
    private func makeGlide(from start: Double, to end: Double, glide: Double, decay: Double, length: Double, volume: Double) -> AVAudioPCMBuffer? {
        let rate = format.sampleRate
        var phase = 0.0
        return makeBuffer(length: length) { _, time in
            let progress = min(1, time / glide)
            let frequency = start * pow(end / start, progress)
            phase += 2 * Double.pi * frequency / rate
            let envelope = min(1, time / 0.004) * exp(-time / decay)
            return envelope * (sin(phase) + 0.2 * sin(2 * phase)) * volume
        }
    }
}

/// Says a color's name when an artist picks it ("Blue!"), in the iPad's own language, to help learn colors.
/// Follows the sound switch, has its own switch for grown-ups, and stays quiet under VoiceOver,
/// which already reads the name.
@MainActor
final class ColorSpeaker {
    static let shared = ColorSpeaker()

    /// UserDefaults key for the grown-ups switch. On until someone turns it off.
    static let enabledKey = "ColorBuddySwift.speakColorNames"

    static var isEnabled: Bool {
        UserDefaults.standard.object(forKey: enabledKey) as? Bool ?? true
    }

    private let synthesizer = AVSpeechSynthesizer()

    private init() {
        // The app's ambient audio session, so the silent switch mutes names like every other sound.
        synthesizer.usesApplicationAudioSession = true
    }

    /// Says a name. `whenAsked` is for a tap that asks to hear it (a sticker, the picture's name):
    /// it speaks even with color names off, as long as sounds are on.
    func say(_ name: String, whenAsked: Bool = false) {
        guard SoundEffects.isEnabled, Self.isEnabled || whenAsked, !UIAccessibility.isVoiceOverRunning, !name.isEmpty else { return }
        // A new pick cuts the last name short, so quick taps through the palette don't queue up.
        synthesizer.stopSpeaking(at: .immediate)
        let utterance = AVSpeechUtterance(string: name)
        utterance.voice = AVSpeechSynthesisVoice(language: Locale.preferredLanguages.first)
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate * 0.9
        utterance.pitchMultiplier = 1.2
        utterance.volume = 0.9
        synthesizer.speak(utterance)
    }
}
