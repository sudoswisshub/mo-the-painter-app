import XCTest

struct Cfg: Decodable {
    var lang: String
    var locale: String
    var out: String
    var artDir: String
    var indexCat: String
    var indexBalloon: String
    var cat: String
    var balloon: String
    var pink: String
    var stripes: String
    var frames: Int
}

final class Shots: XCTestCase {
    var app: XCUIApplication!
    var cfg: Cfg!
    var log = ""

    func note(_ s: String) {
        log += s + "\n"
        try? log.write(toFile: cfg.out + "/log.txt", atomically: true, encoding: .utf8)
    }
    /// The biggest display: the iPhone Duo has a small outer one and a large inner one, and the inner one is what runs the app.
    lazy var screen: XCUIScreen = {
        func area(_ s: XCUIScreen) -> Int { let i = s.screenshot().image.cgImage!; return i.width * i.height }
        return XCUIScreen.screens.max(by: { area($0) < area($1) }) ?? XCUIScreen.main
    }()
    func snap(_ name: String) {
        let png = screen.screenshot().pngRepresentation
        try? png.write(to: URL(fileURLWithPath: cfg.out + "/" + name + ".png"))
    }
    func pause(_ s: Double) { Thread.sleep(forTimeInterval: s) }
    func launch(index: String) {
        if app.state != .notRunning { app.terminate(); pause(1) }
        try? index.write(toFile: cfg.artDir + "/index.json", atomically: true, encoding: .utf8)
        app.launch()
        pause(4)
    }
    func tapOffset(_ x: Double, _ y: Double) { app.coordinate(withNormalizedOffset: CGVector(dx: x, dy: y)).tap() }
    func byID(_ id: String) -> XCUIElement { app.buttons.matching(identifier: id).firstMatch }
    func tapID(_ id: String) {
        let b = byID(id)
        if !b.waitForExistence(timeout: 10) { note("MISSING \(id)\n" + app.debugDescription); XCTFail("missing \(id)"); return }
        b.tap()
    }
    func openKeep(_ title: String) {
        let b = app.buttons.matching(NSPredicate(format: "value == %@", title)).firstMatch
        if !b.waitForExistence(timeout: 15) { note("MISSING keep \(title)\n" + app.debugDescription); XCTFail("missing keep"); return }
        b.tap()
        pause(4.5)
    }
    /// The bottom bar's color button: the only one down there with a value and no symbol name.
    func colorButton() -> XCUIElement {
        let h = app.frame.height
        for b in app.buttons.allElementsBoundByIndex where b.identifier.isEmpty && b.frame.minY > h * 0.85 && b.frame.width > 40 {
            return b
        }
        note("MISSING color button\n" + app.debugDescription); XCTFail("no color button")
        return app.buttons.firstMatch
    }
    /// A swatch by its label; the palette lists line colors above the fill colors, so the lowest match is the fill.
    func swatch(_ label: String) -> XCUIElement {
        let all = app.buttons.matching(NSPredicate(format: "label == %@", label)).allElementsBoundByIndex
        let real = all.filter { $0.frame.width > 20 && $0.frame.minY.isFinite && $0.frame.minY < app.frame.height }
        guard let low = real.max(by: { $0.frame.minY < $1.frame.minY }) else {
            note("MISSING swatch \(label)\n" + app.debugDescription); XCTFail("no swatch \(label)")
            return app.buttons.firstMatch
        }
        return low
    }

    func testCapture() throws {
        let path = ProcessInfo.processInfo.environment["SHOTS_CFG"] ?? "/private/tmp/shots-cfg.json"
        cfg = try JSONDecoder().decode(Cfg.self, from: Data(contentsOf: URL(fileURLWithPath: path)))
        continueAfterFailure = false
        app = XCUIApplication(bundleIdentifier: "com.alice.turcanu.ColorBuddySwift")
        app.launchArguments = ["-AppleLanguages", "(\(cfg.lang))", "-AppleLocale", cfg.locale]

        // 1. The balloon, newest drawing first: "Keep Coloring" opens it.
        launch(index: cfg.indexBalloon)
        openKeep(cfg.balloon)
        snap("01")

        // 2. The cat: pick pink, then the stripes, paint the sweater, then show the color picker.
        launch(index: cfg.indexCat)
        openKeep(cfg.cat)
        colorButton().tap(); pause(1.4)
        swatch(cfg.pink).tap(); pause(1.3)
        colorButton().tap(); pause(1.4)
        let st = app.buttons.matching(NSPredicate(format: "label == %@", cfg.stripes)).firstMatch
        if !st.waitForExistence(timeout: 5) { note("MISSING stripes\n" + app.debugDescription); XCTFail("stripes") }
        st.tap(); pause(1.0)
        tapID("xmark"); pause(1.3)
        // The sweater is part 1, the first button inside the canvas. It isn't "hittable" for XCTest, but a tap relative to it lands.
        let parts = app.webViews.descendants(matching: .button).allElementsBoundByIndex
        guard let sweater = parts.first(where: { $0.frame.width > 40 }) else { note("MISSING sweater\n" + app.debugDescription); XCTFail("no sweater"); return }
        sweater.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        pause(1.6)
        colorButton().tap(); pause(1.8)
        snap("03")
        tapID("xmark"); pause(1.3)
        snap("02")

        // 3. Done: the celebration card comes and goes within a few seconds, so keep taking frames.
        let done = byID("checkmark")
        done.tap()
        for i in 0..<cfg.frames { snap("04_\(i)"); pause(0.3) }
        note("finished")
    }
}
