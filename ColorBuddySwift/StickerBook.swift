import Observation
import SwiftUI

/// A sticker the artist earns by finishing pictures (saving them with Done).
enum Sticker: String, CaseIterable, Identifiable {
    case firstPicture
    case fivePictures
    case tenPictures
    case twentyFivePictures
    case animals
    case vehicles
    case nature
    case food
    case fun
    case ownDrawing
    case everyGroup
    case pageOfTheDay
    case tenDifferent
    case sameAgain
    case threeDays
    case spooky
    case numberWhiz
    case holidayCheer
    case colorHunter
    case weekStar
    case fiftyPictures
    case earlyBird
    case weekendFun
    case twentyDifferent
    case busyBee
    case colorMixer
    case stampFan
    case brushExplorer
    case mirrorMaster
    case magicMaker
    case closeLook
    case hundredPictures
    case patternPro
    case heartCollector
    case santasHelper

    var id: String { rawValue }

    var title: String {
        switch self {
        case .firstPicture: String(localized: "First Picture")
        case .fivePictures: String(localized: "High Five")
        case .tenPictures: String(localized: "Super Artist")
        case .twentyFivePictures: String(localized: "Art Champion")
        case .animals: String(localized: "Animal Friend")
        case .vehicles: String(localized: "Zoom Zoom")
        case .nature: String(localized: "Nature Explorer")
        case .food: String(localized: "Yummy!")
        case .fun: String(localized: "Party Time")
        case .ownDrawing: String(localized: "My Own Drawing")
        case .everyGroup: String(localized: "World Tour")
        case .pageOfTheDay: String(localized: "Sunny Day")
        case .tenDifferent: String(localized: "Collector")
        case .sameAgain: String(localized: "Again!")
        case .threeDays: String(localized: "Every Day")
        case .spooky: String(localized: "Spooky")
        case .numberWhiz: String(localized: "Number Whiz")
        case .holidayCheer: String(localized: "Holiday Cheer")
        case .colorHunter: String(localized: "Color Hunter")
        case .weekStar: String(localized: "Week Star")
        case .fiftyPictures: String(localized: "Art Legend")
        case .earlyBird: String(localized: "Early Bird")
        case .weekendFun: String(localized: "Weekend Fun")
        case .twentyDifferent: String(localized: "Super Collector")
        case .busyBee: String(localized: "Busy Bee")
        case .colorMixer: String(localized: "Color Mixer")
        case .stampFan: String(localized: "Stamp Fan")
        case .brushExplorer: String(localized: "Brush Explorer")
        case .mirrorMaster: String(localized: "Mirror Master")
        case .magicMaker: String(localized: "Magic Maker")
        case .closeLook: String(localized: "Close Look")
        case .hundredPictures: String(localized: "Hundred Club")
        case .patternPro: String(localized: "Pattern Pro")
        case .heartCollector: String(localized: "Heart Collector")
        case .santasHelper: String(localized: "Santa's Helper")
        }
    }

    /// How to earn it, shown under a sticker that is still to come.
    var hint: String {
        switch self {
        case .firstPicture: String(localized: "Finish a picture")
        case .fivePictures: String(localized: "Finish 5 pictures")
        case .tenPictures: String(localized: "Finish 10 pictures")
        case .twentyFivePictures: String(localized: "Finish 25 pictures")
        case .animals: String(localized: "Finish an animal")
        case .vehicles: String(localized: "Finish a vehicle")
        case .nature: String(localized: "Finish a nature picture")
        case .food: String(localized: "Finish a food picture")
        case .fun: String(localized: "Finish a fun picture")
        case .ownDrawing: String(localized: "Finish a drawing in the Draw group")
        case .everyGroup: String(localized: "Finish a picture from every group")
        case .pageOfTheDay: String(localized: "Finish the picture of the day")
        case .tenDifferent: String(localized: "Finish 10 different pictures")
        case .sameAgain: String(localized: "Finish the same picture 3 times")
        case .threeDays: String(localized: "Color 3 days in a row")
        case .spooky: String(localized: "Finish the pumpkin or the ghost")
        case .numberWhiz: String(localized: "Finish a picture with color by number")
        case .holidayCheer: String(localized: "Finish the Christmas tree, the gingerbread, the stocking, the Easter eggs or the Easter basket")
        case .colorHunter: String(localized: "Use today's color on 3 different days")
        case .weekStar: String(localized: "Color 7 days in a row")
        case .fiftyPictures: String(localized: "Finish 50 pictures")
        case .earlyBird: String(localized: "Finish a picture in the morning, before 9")
        case .weekendFun: String(localized: "Finish a picture on a Saturday or Sunday")
        case .twentyDifferent: String(localized: "Finish 20 different pictures")
        case .busyBee: String(localized: "Finish 3 pictures in one day")
        case .colorMixer: String(localized: "Paint with 5 mixed colors")
        case .stampFan: String(localized: "Try 10 different stamps")
        case .brushExplorer: String(localized: "Try 6 different brushes")
        case .mirrorMaster: String(localized: "Try all three mirror styles")
        case .magicMaker: String(localized: "Use the magic wand 3 times")
        case .closeLook: String(localized: "Zoom in on a picture 3 times")
        case .hundredPictures: String(localized: "Finish 100 pictures")
        case .patternPro: String(localized: "Try 8 different paint patterns")
        case .heartCollector: String(localized: "Add 5 pictures to Favorites with the heart")
        case .santasHelper: String(localized: "Finish 3 different Santa pictures")
        }
    }

    var symbolName: String {
        switch self {
        case .firstPicture: "star.fill"
        case .fivePictures: "hand.raised.fill"
        case .tenPictures: "paintpalette.fill"
        case .twentyFivePictures: "trophy.fill"
        case .animals: "pawprint.fill"
        case .vehicles: "car.fill"
        case .nature: "leaf.fill"
        case .food: "fork.knife"
        case .fun: "party.popper.fill"
        case .ownDrawing: "pencil.and.scribble"
        case .everyGroup: "globe.americas.fill"
        case .pageOfTheDay: "sun.max.fill"
        case .tenDifferent: "square.grid.3x3.fill"
        case .sameAgain: "arrow.triangle.2.circlepath"
        case .threeDays: "calendar"
        case .spooky: "moon.stars.fill"
        case .numberWhiz: "number"
        case .holidayCheer: "snowflake"
        case .colorHunter: "eyedropper.halffull"
        case .weekStar: "flame.fill"
        case .fiftyPictures: "medal.fill"
        case .earlyBird: "sunrise.fill"
        case .weekendFun: "gamecontroller.fill"
        case .twentyDifferent: "square.grid.4x3.fill"
        case .busyBee: "hare.fill"
        case .colorMixer: "drop.fill"
        case .stampFan: "seal.fill"
        case .brushExplorer: "paintbrush.fill"
        case .mirrorMaster: "circle.hexagongrid.fill"
        case .magicMaker: "wand.and.stars"
        case .closeLook: "plus.magnifyingglass"
        case .hundredPictures: "rosette"
        case .patternPro: "checkerboard.rectangle"
        case .heartCollector: "heart.fill"
        case .santasHelper: "gift.fill"
        }
    }

    var color: Color {
        switch self {
        case .firstPicture: .paletteYellow
        case .fivePictures: .paletteOrange
        case .tenPictures: .palettePink
        case .twentyFivePictures: .mutedGold
        case .animals: .paletteBrown
        case .vehicles: .paletteRed
        case .nature: .paletteGreen
        case .food: .softOrange
        case .fun: .palettePurple
        case .ownDrawing: .paletteBlue
        case .everyGroup: Color(red: 0.12, green: 0.65, blue: 0.72)
        case .pageOfTheDay: Color(red: 1.0, green: 0.62, blue: 0.12)
        case .tenDifferent: Color(red: 0.36, green: 0.42, blue: 0.85)
        case .sameAgain: Color(red: 0.90, green: 0.30, blue: 0.55)
        case .threeDays: Color(red: 0.20, green: 0.62, blue: 0.48)
        case .spooky: Color(red: 0.98, green: 0.52, blue: 0.10)
        case .numberWhiz: Color(red: 0.12, green: 0.55, blue: 0.85)
        case .holidayCheer: Color(red: 0.16, green: 0.62, blue: 0.38)
        case .colorHunter: Color(red: 0.85, green: 0.35, blue: 0.62)
        case .weekStar: Color(red: 0.95, green: 0.45, blue: 0.12)
        case .fiftyPictures: Color(red: 0.55, green: 0.32, blue: 0.82)
        case .earlyBird: Color(red: 0.96, green: 0.58, blue: 0.30)
        case .weekendFun: Color(red: 0.22, green: 0.66, blue: 0.80)
        case .twentyDifferent: Color(red: 0.55, green: 0.40, blue: 0.85)
        case .busyBee: Color(red: 0.95, green: 0.70, blue: 0.15)
        case .colorMixer: Color(red: 0.20, green: 0.60, blue: 0.78)
        case .stampFan: Color(red: 0.85, green: 0.38, blue: 0.40)
        case .brushExplorer: Color(red: 0.45, green: 0.62, blue: 0.25)
        case .mirrorMaster: Color(red: 0.30, green: 0.45, blue: 0.80)
        case .magicMaker: Color(red: 0.62, green: 0.32, blue: 0.80)
        case .closeLook: Color(red: 0.18, green: 0.58, blue: 0.62)
        case .hundredPictures: Color(red: 0.80, green: 0.20, blue: 0.35)
        case .patternPro: Color(red: 0.25, green: 0.55, blue: 0.70)
        case .heartCollector: Color(red: 0.92, green: 0.30, blue: 0.45)
        case .santasHelper: Color(red: 0.75, green: 0.16, blue: 0.18)
        }
    }

    /// The stamp this sticker unlocks in the coloring screen, if any.
    var unlockedStamp: StampShape? {
        StampShape.allCases.first { $0.unlockingSticker == self }
    }

    /// The groups that each have a sticker of their own (and count toward World Tour).
    private static let groupStickers: [ColoringCategory: Sticker] = [
        .animals: .animals, .vehicles: .vehicles, .nature: .nature, .food: .food, .fun: .fun,
    ]

    /// Stickers the finished drawings already earn. Page of the Day is earned only at the moment of
    /// finishing (see `StickerBook.recordFinished`), since a drawing doesn't remember which day it was done.
    static func earned(by artworks: [Artwork]) -> Set<Sticker> {
        let finished = artworks.filter(\.isFinished).compactMap(\.page)
        var earned: Set<Sticker> = []
        if finished.count >= 1 { earned.insert(.firstPicture) }
        if finished.count >= 5 { earned.insert(.fivePictures) }
        if finished.count >= 10 { earned.insert(.tenPictures) }
        if finished.count >= 25 { earned.insert(.twentyFivePictures) }
        if finished.count >= 50 { earned.insert(.fiftyPictures) }
        if finished.count >= 100 { earned.insert(.hundredPictures) }

        let pages = Set(finished)
        if pages.count >= 10 { earned.insert(.tenDifferent) }
        if pages.count >= 20 { earned.insert(.twentyDifferent) }
        if pages.contains(where: \.isForDrawing) { earned.insert(.ownDrawing) }
        if pages.contains(.pumpkin) || pages.contains(.ghost) || pages.contains(.spider) || pages.contains(.bat) { earned.insert(.spooky) }
        if pages.contains(.christmastree) || pages.contains(.gingerbread) || pages.contains(.stocking) || pages.contains(.eastereggs) || pages.contains(.easterbasket) { earned.insert(.holidayCheer) }

        if pages.intersection(SantaEdition.pages).count >= 3 { earned.insert(.santasHelper) }

        var counts: [ColoringPage: Int] = [:]
        for page in finished where page != .blank { counts[page, default: 0] += 1 }
        if counts.values.contains(where: { $0 >= 3 }) { earned.insert(.sameAgain) }

        var groups = 0
        for (category, sticker) in groupStickers where category.pages.contains(where: pages.contains) {
            earned.insert(sticker)
            groups += 1
        }
        if groups == groupStickers.count { earned.insert(.everyGroup) }
        return earned
    }

    /// How far along a sticker that takes several steps is, as (done, goal); nil for one-step stickers.
    @MainActor
    func progress(in artworks: [Artwork]) -> (done: Int, goal: Int)? {
        let finished = artworks.filter(\.isFinished).compactMap(\.page)
        func capped(_ done: Int, _ goal: Int) -> (Int, Int) { (min(done, goal), goal) }
        switch self {
        case .fivePictures: return capped(finished.count, 5)
        case .tenPictures: return capped(finished.count, 10)
        case .twentyFivePictures: return capped(finished.count, 25)
        case .fiftyPictures: return capped(finished.count, 50)
        case .hundredPictures: return capped(finished.count, 100)
        case .patternPro: return capped(StickerBook.effectsTried.count, 8)
        case .heartCollector: return capped(StickerBook.favoriteCount, 5)
        case .tenDifferent: return capped(Set(finished).count, 10)
        case .twentyDifferent: return capped(Set(finished).count, 20)
        case .sameAgain:
            var counts: [ColoringPage: Int] = [:]
            for page in finished where page != .blank { counts[page, default: 0] += 1 }
            return capped(counts.values.max() ?? 0, 3)
        case .everyGroup:
            let pages = Set(finished)
            return capped(Self.groupStickers.keys.filter { $0.pages.contains(where: pages.contains) }.count, Self.groupStickers.count)
        case .threeDays:
            // Days in a row with coloring, ending today.
            let streak = DailyColoringTime.lastDays(3).reversed().prefix { $0.seconds >= 60 }.count
            return capped(streak, 3)
        case .colorHunter: return capped(DailyColor.daysDone, 3)
        case .weekStar: return capped(DailyColoringTime.streak(), 7)
        case .colorMixer: return capped(StickerBook.mixesUsed, 5)
        case .stampFan: return capped(StickerBook.stampsTried.count, 10)
        case .brushExplorer: return capped(StickerBook.brushesTried.count, 6)
        case .mirrorMaster: return capped(StickerBook.mirrorsTried.count, 3)
        case .magicMaker: return capped(StickerBook.magicCasts, 3)
        case .closeLook: return capped(StickerBook.zoomsIn, 3)
        case .santasHelper: return capped(Set(finished).intersection(SantaEdition.pages).count, 3)
        default: return nil
        }
    }
}

/// The stickers earned so far. Kept on their own, so deleting a drawing never takes a sticker away.
@MainActor
@Observable
final class StickerBook {
    static let shared = StickerBook()

    private static let earnedKey = "ColorBuddySwift.stickers.earned"
    private static let unseenKey = "ColorBuddySwift.stickers.unseen"
    private static let datesKey = "ColorBuddySwift.stickers.dates"

    private(set) var earned: Set<Sticker>
    /// Earned since the sticker book was last opened; they get a "New!" tag there.
    private(set) var unseen: Set<Sticker>
    /// When each sticker was earned. Stickers from before dates were kept have none.
    private(set) var earnedDates: [Sticker: Date]
    /// Goes up each time a sticker is earned, so the library can greet it.
    private(set) var arrivals = 0
    /// The stickers from the latest arrival and when they came, so the "Great job!" card can show
    /// the ones a finished picture just earned.
    private(set) var lastArrived: [Sticker] = []
    private(set) var lastArrivedAt: Date?

    /// Stickers earned in the last few seconds, in book order.
    func justEarned(within seconds: TimeInterval = 5) -> [Sticker] {
        guard let at = lastArrivedAt, Date.now.timeIntervalSince(at) < seconds else { return [] }
        return lastArrived
    }

    private init() {
        earned = Self.load(Self.earnedKey)
        unseen = Self.load(Self.unseenKey)
        let stored = UserDefaults.standard.dictionary(forKey: Self.datesKey) as? [String: Double] ?? [:]
        earnedDates = Dictionary(uniqueKeysWithValues: stored.compactMap { key, seconds in
            Sticker(rawValue: key).map { ($0, Date(timeIntervalSince1970: seconds)) }
        })
    }

    /// Picks up stickers the drawings earn, including ones from before the sticker book existed,
    /// and the one for coloring a few days running.
    func update(from artworks: [Artwork]) {
        var stickers = Sticker.earned(by: artworks)
        if DailyColoringTime.lastDays(3).allSatisfy({ $0.seconds >= 60 }) {
            stickers.insert(.threeDays)
        }
        if DailyColoringTime.streak() >= 7 {
            stickers.insert(.weekStar)
        }
        if Self.favoriteCount >= 5 {
            stickers.insert(.heartCollector)
        }
        add(stickers)
    }

    /// Called when a drawing is saved with Done, after it is marked finished in the store.
    func recordFinished(_ page: ColoringPage, artworks: [Artwork], withNumbers: Bool = false) {
        var stickers = Sticker.earned(by: artworks)
        if DailyColor.daysDone >= 3 {
            stickers.insert(.colorHunter)
        }
        if page == ColoringPage.pageOfTheDay() {
            stickers.insert(.pageOfTheDay)
        }
        if withNumbers {
            stickers.insert(.numberWhiz)
        }
        // Finished in the morning: from 6 until 9.
        if (6..<9).contains(Calendar.current.component(.hour, from: .now)) {
            stickers.insert(.earlyBird)
        }
        if Calendar.current.isDateInWeekend(.now) {
            stickers.insert(.weekendFun)
        }
        // Three drawings finished today (a drawing's date moves forward with each edit, so only today's count).
        if artworks.filter({ $0.isFinished && Calendar.current.isDateInToday($0.updated) }).count >= 3 {
            stickers.insert(.busyBee)
        }
        add(stickers)
    }

    /// How many mixed colors have been used for painting (kept on its own, since mixing isn't tied to a drawing).
    static var mixesUsed: Int { UserDefaults.standard.integer(forKey: "ColorBuddySwift.stickers.mixes") }

    /// Called when a color from the mixing bowl is used for painting; five of them earn Color Mixer.
    func recordMix() {
        let count = Self.mixesUsed + 1
        UserDefaults.standard.set(count, forKey: "ColorBuddySwift.stickers.mixes")
        if count >= 5 { add([.colorMixer]) }
    }

    /// The stamps an artist has picked, by name, kept on their own.
    static var stampsTried: Set<String> {
        Set(UserDefaults.standard.stringArray(forKey: "ColorBuddySwift.stickers.stampsTried") ?? [])
    }

    /// Called when a stamp is picked; ten different ones earn Stamp Fan.
    func recordStamp(_ shape: StampShape) {
        var tried = Self.stampsTried
        guard tried.insert(shape.rawValue).inserted else { return }
        UserDefaults.standard.set(tried.sorted(), forKey: "ColorBuddySwift.stickers.stampsTried")
        if tried.count >= 10 { add([.stampFan]) }
    }

    /// The brushes an artist has picked, by name, kept on their own.
    static var brushesTried: Set<String> {
        Set(UserDefaults.standard.stringArray(forKey: "ColorBuddySwift.stickers.brushesTried") ?? [])
    }

    /// Called when a brush is picked; six different ones earn Brush Explorer.
    func recordBrush(_ style: BrushStyle) {
        var tried = Self.brushesTried
        guard tried.insert(style.rawValue).inserted else { return }
        UserDefaults.standard.set(tried.sorted(), forKey: "ColorBuddySwift.stickers.brushesTried")
        if tried.count >= 6 { add([.brushExplorer]) }
    }

    /// The mirror styles an artist has tried, by name, kept on their own.
    static var mirrorsTried: Set<String> {
        Set(UserDefaults.standard.stringArray(forKey: "ColorBuddySwift.stickers.mirrorsTried") ?? [])
    }

    /// Called when mirror drawing is switched to a style; all three earn Mirror Master.
    func recordMirror(_ style: MirrorStyle) {
        var tried = Self.mirrorsTried
        guard tried.insert(style.rawValue).inserted else { return }
        UserDefaults.standard.set(tried.sorted(), forKey: "ColorBuddySwift.stickers.mirrorsTried")
        if tried.count >= MirrorStyle.allCases.count { add([.mirrorMaster]) }
    }

    /// How many times the magic wand has been used, kept on its own.
    static var magicCasts: Int { UserDefaults.standard.integer(forKey: "ColorBuddySwift.stickers.magicCasts") }

    /// Called when the magic wand fills the page; three casts earn Magic Maker.
    func recordMagic() {
        let count = Self.magicCasts + 1
        UserDefaults.standard.set(count, forKey: "ColorBuddySwift.stickers.magicCasts")
        if count >= 3 { add([.magicMaker]) }
    }

    /// How many times a picture has been zoomed in on, kept on its own.
    static var zoomsIn: Int { UserDefaults.standard.integer(forKey: "ColorBuddySwift.stickers.zooms") }

    /// Called when a picture is zoomed in on; three zooms earn Close Look.
    func recordZoom() {
        let count = Self.zoomsIn + 1
        UserDefaults.standard.set(count, forKey: "ColorBuddySwift.stickers.zooms")
        if count >= 3 { add([.closeLook]) }
    }

    /// How many pictures are in Favorites (kept as a comma-separated list of page names).
    static var favoriteCount: Int {
        (UserDefaults.standard.string(forKey: ArtworkStore.favoritesKey) ?? "").split(separator: ",").count
    }

    /// The paint patterns an artist has picked, by name, kept on their own.
    static var effectsTried: Set<String> {
        Set(UserDefaults.standard.stringArray(forKey: "ColorBuddySwift.stickers.effectsTried") ?? [])
    }

    /// Called when a paint pattern is picked; eight different ones earn Pattern Pro.
    func recordEffect(_ effect: PaintEffect) {
        guard effect != .plain else { return }
        var tried = Self.effectsTried
        guard tried.insert(effect.rawValue).inserted else { return }
        UserDefaults.standard.set(tried.sorted(), forKey: "ColorBuddySwift.stickers.effectsTried")
        if tried.count >= 8 { add([.patternPro]) }
    }

    func markAllSeen() {
        guard !unseen.isEmpty else { return }
        unseen = []
        save()
    }

    /// For the grown-ups area: starts the book over. Stickers the drawings still on this device earn
    /// stay, since the library would hand them straight back anyway.
    func reset(keeping artworks: [Artwork]) {
        earned = Sticker.earned(by: artworks)
        unseen = []
        earnedDates = earnedDates.filter { earned.contains($0.key) }
        save()
    }

    /// For backups: each earned sticker and when it was earned.
    var backupRecord: [String: Double] {
        Dictionary(uniqueKeysWithValues: earned.map { ($0.rawValue, (earnedDates[$0] ?? .now).timeIntervalSince1970) })
    }

    /// Adds a backup's stickers, keeping their dates; stickers already here keep theirs.
    func restore(_ record: [String: Double]) {
        var changed = false
        for (key, seconds) in record {
            guard let sticker = Sticker(rawValue: key), !earned.contains(sticker) else { continue }
            earned.insert(sticker)
            earnedDates[sticker] = Date(timeIntervalSince1970: seconds)
            changed = true
        }
        if changed { save() }
    }

    private func add(_ stickers: Set<Sticker>) {
        let new = stickers.subtracting(earned)
        guard !new.isEmpty else { return }
        earned.formUnion(new)
        unseen.formUnion(new)
        let now = Date.now
        for sticker in new { earnedDates[sticker] = now }
        lastArrived = Sticker.allCases.filter(new.contains)
        lastArrivedAt = .now
        arrivals += 1
        save()
    }

    private func save() {
        let defaults = UserDefaults.standard
        defaults.set(earned.map(\.rawValue).sorted(), forKey: Self.earnedKey)
        defaults.set(unseen.map(\.rawValue).sorted(), forKey: Self.unseenKey)
        defaults.set(Dictionary(uniqueKeysWithValues: earnedDates.map { ($0.key.rawValue, $0.value.timeIntervalSince1970) }), forKey: Self.datesKey)
    }

    private static func load(_ key: String) -> Set<Sticker> {
        let raw = UserDefaults.standard.stringArray(forKey: key) ?? []
        return Set(raw.compactMap(Sticker.init(rawValue:)))
    }
}
