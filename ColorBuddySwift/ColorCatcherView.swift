import AVFoundation
import SwiftUI

/// Color Catcher: point the camera at a toy, a leaf or a sock and catch its color for the palette.
/// Off until a grown-up turns it on. Frames are only looked at while the screen is open,
/// one small spot in the middle, and never saved or sent anywhere.
enum ColorCatcher {
    static let enabledKey = "ColorBuddySwift.colorCatcher"

    static var hasCamera: Bool {
        AVCaptureDevice.default(for: .video) != nil
    }

    /// The palette color closest to a caught one, so it can be said by name ("like Blue").
    static func nearestPaletteColor(to color: Color) -> PaletteColor? {
        let target = components(of: color)
        return ColoringView.palette.min { first, second in
            distance(components(of: first.color), target) < distance(components(of: second.color), target)
        }
    }

    private static func components(of color: Color) -> (CGFloat, CGFloat, CGFloat) {
        var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
        UIColor(color).getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        return (red, green, blue)
    }

    /// Weighted the way eyes are: green differences show the most, blue the least.
    private static func distance(_ a: (CGFloat, CGFloat, CGFloat), _ b: (CGFloat, CGFloat, CGFloat)) -> CGFloat {
        let red = a.0 - b.0, green = a.1 - b.1, blue = a.2 - b.2
        return 0.3 * red * red + 0.59 * green * green + 0.11 * blue * blue
    }
}

/// Runs the camera and reports the average color of a small spot in the middle, about ten times a second.
final class CameraColorModel: NSObject, ObservableObject, AVCaptureVideoDataOutputSampleBufferDelegate {
    enum Status { case starting, running, denied, unavailable }

    @Published private(set) var status: Status = .starting
    @Published private(set) var liveColor: Color = .white

    let session = AVCaptureSession()
    private let queue = DispatchQueue(label: "ColorBuddySwift.colorCatcher", qos: .userInitiated)
    /// Read and written on `queue` only.
    private var lastSample = Date.distantPast

    func start() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            run()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { granted in
                DispatchQueue.main.async {
                    if granted { self.run() } else { self.status = .denied }
                }
            }
        default:
            status = .denied
        }
    }

    func stop() {
        queue.async {
            if self.session.isRunning { self.session.stopRunning() }
        }
    }

    private func run() {
        queue.async {
            if self.session.inputs.isEmpty {
                guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back)
                        ?? AVCaptureDevice.default(for: .video),
                      let input = try? AVCaptureDeviceInput(device: device),
                      self.session.canAddInput(input) else {
                    DispatchQueue.main.async { self.status = .unavailable }
                    return
                }
                self.session.beginConfiguration()
                self.session.sessionPreset = .medium
                self.session.addInput(input)
                let output = AVCaptureVideoDataOutput()
                output.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA]
                output.alwaysDiscardsLateVideoFrames = true
                output.setSampleBufferDelegate(self, queue: self.queue)
                if self.session.canAddOutput(output) {
                    self.session.addOutput(output)
                }
                self.session.commitConfiguration()
            }
            if !self.session.isRunning {
                self.session.startRunning()
            }
            DispatchQueue.main.async { self.status = .running }
        }
    }

    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        let now = Date()
        guard now.timeIntervalSince(lastSample) > 0.1, let buffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        lastSample = now

        CVPixelBufferLockBaseAddress(buffer, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(buffer, .readOnly) }
        guard let base = CVPixelBufferGetBaseAddress(buffer) else { return }
        let width = CVPixelBufferGetWidth(buffer)
        let height = CVPixelBufferGetHeight(buffer)
        let rowBytes = CVPixelBufferGetBytesPerRow(buffer)
        let radius = max(2, min(width, height) / 30)
        let centerX = width / 2
        let centerY = height / 2
        let pixels = base.assumingMemoryBound(to: UInt8.self)

        var red = 0, green = 0, blue = 0, count = 0
        for y in stride(from: max(0, centerY - radius), to: min(height, centerY + radius), by: 2) {
            for x in stride(from: max(0, centerX - radius), to: min(width, centerX + radius), by: 2) {
                let offset = y * rowBytes + x * 4
                blue += Int(pixels[offset])
                green += Int(pixels[offset + 1])
                red += Int(pixels[offset + 2])
                count += 1
            }
        }
        guard count > 0 else { return }
        let color = Color(
            red: Double(red) / Double(count) / 255,
            green: Double(green) / Double(count) / 255,
            blue: Double(blue) / Double(count) / 255
        )
        DispatchQueue.main.async { self.liveColor = color }
    }
}

/// The camera picture, turned to match the screen.
private struct CameraPreview: UIViewRepresentable {
    let session: AVCaptureSession

    final class PreviewView: UIView {
        override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
        var previewLayer: AVCaptureVideoPreviewLayer { layer as! AVCaptureVideoPreviewLayer }

        override func layoutSubviews() {
            super.layoutSubviews()
            guard let connection = previewLayer.connection else { return }
            let angle: CGFloat = switch window?.windowScene?.interfaceOrientation {
            case .landscapeLeft?: 180
            case .landscapeRight?: 0
            case .portraitUpsideDown?: 270
            default: 90
            }
            if connection.isVideoRotationAngleSupported(angle) {
                connection.videoRotationAngle = angle
            }
        }
    }

    func makeUIView(context: Context) -> PreviewView {
        let view = PreviewView()
        view.previewLayer.session = session
        view.previewLayer.videoGravity = .resizeAspectFill
        return view
    }

    func updateUIView(_ uiView: PreviewView, context: Context) {
        uiView.setNeedsLayout()
    }
}

struct ColorCatcherView: View {
    /// The caught color and the palette name it's closest to.
    let onCatch: (Color, String?) -> Void
    let onClose: () -> Void

    @StateObject private var camera = CameraColorModel()
    @State private var caught: Color?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var todaysColor: PaletteColor { DailyColor.swatch() }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            switch camera.status {
            case .running, .starting:
                CameraPreview(session: camera.session)
                    .ignoresSafeArea()
                    .accessibilityHidden(true)
                aim
            case .denied:
                message("Ask a grown-up to let Mo the Painter use the camera in Settings.", symbol: "camera.fill")
            case .unavailable:
                message("This device has no camera to catch colors with.", symbol: "camera.fill")
            }

            VStack {
                HStack {
                    Label {
                        Text("Can you find something \(todaysColor.name)?")
                    } icon: {
                        Circle().fill(todaysColor.color).frame(width: 20, height: 20)
                            .overlay(Circle().stroke(.white, lineWidth: 2))
                    }
                    .font(.system(.headline, design: .rounded).weight(.bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(Color.black.opacity(0.4), in: Capsule())

                    Spacer()

                    Button(action: onClose) {
                        Image(systemName: "xmark")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 48, height: 48)
                            .background(Color.black.opacity(0.4), in: Circle())
                    }
                    .buttonStyle(.plain)
                    .keyboardShortcut(.cancelAction)
                    .accessibilityLabel("Close")
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)

                Spacer()

                if camera.status == .running {
                    catchButton
                        .padding(.bottom, 30)
                }
            }
        }
        .onAppear { camera.start() }
        .onDisappear { camera.stop() }
    }

    /// The ring in the middle shows the color it's looking at right now.
    private var aim: some View {
        ZStack {
            Circle()
                .fill(caught ?? camera.liveColor)
                .frame(width: 70, height: 70)
                .overlay(Circle().stroke(.white, lineWidth: 5))
                .shadow(color: .black.opacity(0.35), radius: 6)
                // Sparkles fly out of the color the moment it's caught.
                .overlay {
                    if caught != nil && !reduceMotion {
                        SparkleBurst()
                            .frame(width: 220, height: 220)
                    }
                }
                .offset(y: -90)
            Circle()
                .stroke(.white, lineWidth: 4)
                .frame(width: 54, height: 54)
                .shadow(color: .black.opacity(0.4), radius: 3)
            Circle()
                .fill(.white)
                .frame(width: 6, height: 6)
        }
        .scaleEffect(caught == nil ? 1 : 1.25)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private var catchButton: some View {
        Button(action: catchColor) {
            VStack(spacing: 6) {
                Circle()
                    .fill(camera.liveColor)
                    .frame(width: 84, height: 84)
                    .overlay(Circle().stroke(.white, lineWidth: 6))
                    .overlay(
                        Image(systemName: "hand.raised.fill")
                            .font(.system(size: 30, weight: .bold))
                            .foregroundStyle(.white)
                            .shadow(color: .black.opacity(0.4), radius: 2)
                    )
                    .shadow(color: .black.opacity(0.35), radius: 8, y: 4)
                Text("Catch!")
                    .font(.system(.title3, design: .rounded).weight(.heavy))
                    .foregroundStyle(.white)
                    .shadow(color: .black.opacity(0.5), radius: 2)
            }
        }
        .buttonStyle(SquishButtonStyle())
        .disabled(caught != nil)
        .keyboardShortcut(.defaultAction)
        .accessibilityLabel("Catch this color")
    }

    private func message(_ text: LocalizedStringKey, symbol: String) -> some View {
        VStack(spacing: 14) {
            Image(systemName: symbol)
                .font(.system(size: 44, weight: .bold))
            Text(text)
                .font(.system(.title3, design: .rounded).weight(.bold))
                .multilineTextAlignment(.center)
        }
        .foregroundStyle(.white)
        .padding(32)
    }

    private func catchColor() {
        let color = camera.liveColor
        withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) { caught = color }
        UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
        let nearest = ColorCatcher.nearestPaletteColor(to: color)
        if nearest?.name == todaysColor.name {
            SoundEffects.shared.playCelebration()
            ColorSpeaker.shared.say(String(localized: "You found it!") + " " + todaysColor.name, whenAsked: true)
        } else {
            SoundEffects.shared.play(.stamp)
            if let nearest { ColorSpeaker.shared.say(nearest.name, whenAsked: true) }
        }
        // A moment to see the catch before going back to the picture.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
            onCatch(color, nearest?.name)
        }
    }
}
