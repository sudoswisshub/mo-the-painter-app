import AVFoundation
import Observation
import SwiftUI

/// Talking Pictures: an artist can record a few words about a finished drawing ("this is my dog Max"),
/// heard again in the gallery, the Art Show and Color World. Off until a grown-up turns it on.
/// Recordings stay on the device next to the drawings, go into backups, and are erased with the drawing.
@Observable
final class VoiceNotes {
    static let shared = VoiceNotes()

    static let enabledKey = "ColorBuddySwift.talkingPictures"
    static let maxSeconds: TimeInterval = 15

    static var isEnabled: Bool {
        UserDefaults.standard.bool(forKey: enabledKey)
    }

    /// Drawings that have a recording.
    private(set) var ids: Set<UUID> = []
    /// The drawing whose recording is playing right now.
    private(set) var playing: UUID?

    @ObservationIgnored private var durations: [UUID: TimeInterval] = [:]
    @ObservationIgnored private var player: AVAudioPlayer?
    @ObservationIgnored private var playerDelegate = PlayerDelegate()

    init() {
        let names = (try? FileManager.default.contentsOfDirectory(atPath: Self.directory.path)) ?? []
        ids = Set(names.compactMap { name in
            name.hasSuffix(".m4a") ? UUID(uuidString: String(name.dropLast(4))) : nil
        })
        playerDelegate.onFinish = { [weak self] in self?.playing = nil }
    }

    static var directory: URL {
        ArtworkStore.baseDirectory.appending(path: "VoiceNotes", directoryHint: .isDirectory)
    }

    static func url(for id: UUID) -> URL {
        directory.appending(path: "\(id.uuidString).m4a")
    }

    func has(_ id: UUID) -> Bool { ids.contains(id) }

    /// How long a recording lasts, so the Art Show can wait for it to end.
    func duration(of id: UUID) -> TimeInterval {
        guard has(id) else { return 0 }
        if let known = durations[id] { return known }
        let length = (try? AVAudioPlayer(contentsOf: Self.url(for: id)))?.duration ?? 0
        durations[id] = length
        return length
    }

    /// Moves a finished recording into place for a drawing, replacing any older one.
    func keep(_ recording: URL, for id: UUID) {
        let manager = FileManager.default
        try? manager.createDirectory(at: Self.directory, withIntermediateDirectories: true)
        let target = Self.url(for: id)
        try? manager.removeItem(at: target)
        guard (try? manager.moveItem(at: recording, to: target)) != nil else { return }
        durations[id] = nil
        ids.insert(id)
    }

    func data(for id: UUID) -> Data? {
        guard has(id) else { return nil }
        return try? Data(contentsOf: Self.url(for: id))
    }

    /// From a backup. Never replaces a recording that's already here.
    func restore(_ data: Data, for id: UUID) {
        guard !has(id) else { return }
        try? FileManager.default.createDirectory(at: Self.directory, withIntermediateDirectories: true)
        guard (try? data.write(to: Self.url(for: id), options: .atomic)) != nil else { return }
        ids.insert(id)
    }

    func delete(_ id: UUID) {
        if playing == id { stop() }
        try? FileManager.default.removeItem(at: Self.url(for: id))
        durations[id] = nil
        ids.remove(id)
    }

    /// Plays a drawing's recording, cutting off any other. Returns false when there's nothing to play.
    @discardableResult
    func play(_ id: UUID) -> Bool {
        guard has(id), SoundEffects.isEnabled else { return false }
        stop()
        guard let player = try? AVAudioPlayer(contentsOf: Self.url(for: id)) else { return false }
        player.delegate = playerDelegate
        player.volume = 1
        self.player = player
        playing = id
        player.play()
        return true
    }

    func stop() {
        player?.stop()
        player = nil
        playing = nil
    }

    private final class PlayerDelegate: NSObject, AVAudioPlayerDelegate {
        var onFinish: (() -> Void)?
        func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
            DispatchQueue.main.async { self.onFinish?() }
        }
    }
}

/// Records up to 15 seconds with one big button, then offers to listen, keep it or try again.
final class VoiceRecorderModel: NSObject, ObservableObject, AVAudioRecorderDelegate {
    enum Status { case idle, recording, recorded, denied, failed }

    @Published private(set) var status: Status = .idle
    @Published private(set) var elapsed: TimeInterval = 0

    private var recorder: AVAudioRecorder?
    private var timer: Timer?
    private var preview: AVAudioPlayer?
    let fileURL = FileManager.default.temporaryDirectory.appending(path: "voice-\(UUID().uuidString).m4a")

    func toggle() {
        status == .recording ? finish() : begin()
    }

    private func begin() {
        AVAudioApplication.requestRecordPermission { granted in
            DispatchQueue.main.async {
                if granted { self.startRecording() } else { self.status = .denied }
            }
        }
    }

    private func startRecording() {
        preview?.stop()
        VoiceNotes.shared.stop()
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker])
            try session.setActive(true)
            let settings: [String: Any] = [
                AVFormatIDKey: kAudioFormatMPEG4AAC,
                AVSampleRateKey: 22_050,
                AVNumberOfChannelsKey: 1,
                AVEncoderAudioQualityKey: AVAudioQuality.medium.rawValue,
            ]
            let recorder = try AVAudioRecorder(url: fileURL, settings: settings)
            recorder.delegate = self
            guard recorder.record(forDuration: VoiceNotes.maxSeconds) else { throw CocoaError(.fileWriteUnknown) }
            self.recorder = recorder
            elapsed = 0
            status = .recording
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
            timer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
                guard let self, let recorder = self.recorder else { return }
                self.elapsed = recorder.currentTime
            }
        } catch {
            status = .failed
            restoreSession()
        }
    }

    private func finish() {
        recorder?.stop()
    }

    func audioRecorderDidFinishRecording(_ recorder: AVAudioRecorder, successfully flag: Bool) {
        DispatchQueue.main.async {
            self.timer?.invalidate()
            self.timer = nil
            self.recorder = nil
            // Very short presses are taps, not words.
            let long = (try? AVAudioPlayer(contentsOf: self.fileURL))?.duration ?? 0
            self.status = flag && long > 0.5 ? .recorded : .idle
            self.restoreSession()
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        }
    }

    func playBack() {
        guard status == .recorded, let player = try? AVAudioPlayer(contentsOf: fileURL) else { return }
        preview = player
        player.play()
    }

    func cancel() {
        recorder?.stop()
        recorder?.deleteRecording()
        timer?.invalidate()
        timer = nil
        preview?.stop()
        try? FileManager.default.removeItem(at: fileURL)
        restoreSession()
    }

    /// Back to the app's usual ambient sound, so the silent switch mutes its sounds again.
    private func restoreSession() {
        try? AVAudioSession.sharedInstance().setCategory(.ambient)
    }
}

struct VoiceNoteView: View {
    let artworkID: UUID
    let picture: UIImage?
    let onClose: () -> Void

    @StateObject private var recorder = VoiceRecorderModel()
    @State private var notes = VoiceNotes.shared
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: 22) {
            HStack {
                Spacer()
                Button {
                    recorder.cancel()
                    onClose()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 48, height: 48)
                        .background(Color.black.opacity(0.18), in: Circle())
                }
                .buttonStyle(.plain)
                .keyboardShortcut(.cancelAction)
                .accessibilityLabel("Close")
            }

            if let picture {
                Image(uiImage: picture)
                    .resizable()
                    .scaledToFit()
                    .padding(8)
                    .background(.white)
                    .frame(maxWidth: 260, maxHeight: 220)
                    .shadow(color: .black.opacity(0.2), radius: 6, y: 4)
                    .accessibilityHidden(true)
            }

            Text(prompt)
                .font(.system(.title2, design: .rounded).weight(.heavy))
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)

            recordButton

            HStack(spacing: 14) {
                if recorder.status == .recorded {
                    pill("Listen", symbol: "play.fill", color: .paletteBlue) { recorder.playBack() }
                    pill("Keep it", symbol: "checkmark", color: .paletteGreen) {
                        notes.keep(recorder.fileURL, for: artworkID)
                        SoundEffects.shared.play(.stamp)
                        onClose()
                    }
                } else if recorder.status != .recording && notes.has(artworkID) {
                    pill("Listen", symbol: "play.fill", color: .paletteBlue) { notes.play(artworkID) }
                    pill("Delete", symbol: "trash.fill", color: .paletteRed) { notes.delete(artworkID) }
                }
            }
            .frame(minHeight: 50)

            Spacer(minLength: 0)
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Evening.backdrop.ignoresSafeArea())
        .onDisappear { recorder.cancel() }
    }

    private var prompt: LocalizedStringKey {
        switch recorder.status {
        case .recording: "I'm listening…"
        case .recorded: "Want to keep it?"
        case .denied: "Ask a grown-up to let Mo the Painter use the microphone in Settings."
        case .failed: "The microphone isn't working right now."
        case .idle: "Tell us about your picture!"
        }
    }

    private var recordButton: some View {
        let recording = recorder.status == .recording
        return Button(action: recorder.toggle) {
            ZStack {
                Circle()
                    .fill(recording ? Color.paletteRed : .white)
                    .frame(width: 120, height: 120)
                    .shadow(color: .black.opacity(0.22), radius: 8, y: 5)
                Circle()
                    .trim(from: 0, to: recording ? CGFloat(recorder.elapsed / VoiceNotes.maxSeconds) : 0)
                    .stroke(.white, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .frame(width: 104, height: 104)
                Image(systemName: recording ? "stop.fill" : "mic.fill")
                    .font(.system(size: 46, weight: .bold))
                    .foregroundStyle(recording ? .white : Color.paletteRed)
                    .symbolEffect(.pulse, isActive: recording && !reduceMotion)
            }
        }
        .buttonStyle(.plain)
        .disabled(recorder.status == .denied)
        .accessibilityLabel(recording ? Text("Stop recording") : Text("Record"))
    }

    private func pill(_ title: LocalizedStringKey, symbol: String, color: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: symbol)
                .font(.system(.headline, design: .rounded).weight(.bold))
                .foregroundStyle(.white)
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
                .background(color, in: Capsule())
        }
        .buttonStyle(.plain)
    }
}
