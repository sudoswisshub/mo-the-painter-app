import SwiftUI

enum ColoringTool: String {
    case bucket
    case brush
    case stamp
    case eraser

    var label: String {
        switch self {
        case .bucket: String(localized: "Fill")
        case .brush: String(localized: "Brush")
        case .stamp: String(localized: "Stamp")
        case .eraser: String(localized: "Eraser")
        }
    }
}

/// How a color is laid down. Everything but plain and rainbow puts a white pattern on the chosen color;
/// rainbow ignores the color. The drawing page understands the strings paint(with:) makes.
enum PaintEffect: String, CaseIterable, Identifiable {
    case plain
    case glitter
    case dots
    case stripes
    case checks
    case zigzag
    case diamonds
    case waves
    case stars
    case hearts
    case moons
    case flowers
    case confetti
    case fade
    case rainbow

    var id: String { rawValue }

    var title: String {
        switch self {
        case .plain: String(localized: "Plain")
        case .glitter: String(localized: "Glitter")
        case .dots: String(localized: "Dots")
        case .stripes: String(localized: "Stripes")
        case .checks: String(localized: "Checks")
        case .zigzag: String(localized: "Zigzag")
        case .diamonds: String(localized: "Diamonds")
        case .waves: String(localized: "Waves")
        case .stars: String(localized: "Stars")
        case .hearts: String(localized: "Hearts")
        case .moons: String(localized: "Moons")
        case .flowers: String(localized: "Flowers")
        case .confetti: String(localized: "Confetti")
        case .fade: String(localized: "Fade")
        case .rainbow: String(localized: "Rainbow")
        }
    }

    func paint(with hex: String) -> String {
        switch self {
        case .plain: hex
        case .rainbow: "rainbow"
        default: "\(rawValue):\(hex)"
        }
    }

    /// The same six colors the drawing page uses for its rainbow.
    static let rainbowColors: [Color] = [
        Color(red: 0.94, green: 0.24, blue: 0.24),
        Color(red: 1.00, green: 0.54, blue: 0.12),
        Color(red: 1.00, green: 0.82, blue: 0.25),
        Color(red: 0.25, green: 0.75, blue: 0.40),
        Color(red: 0.24, green: 0.48, blue: 0.96),
        Color(red: 0.61, green: 0.22, blue: 0.95)
    ]
}

/// How mirror drawing copies each stroke and stamp, once mirror is on.
enum MirrorStyle: String, CaseIterable {
    /// Left to right.
    case sides = "two"
    /// Into all four corners.
    case kaleidoscope = "four"
    /// Turned around the middle six times.
    case snowflake = "six"

    var title: String {
        switch self {
        case .sides: String(localized: "Mirror")
        case .kaleidoscope: String(localized: "Kaleidoscope")
        case .snowflake: String(localized: "Snowflake")
        }
    }

    /// The picker button's symbol.
    var symbolName: String {
        switch self {
        case .sides: "arrow.left.and.right.righttriangle.left.righttriangle.right.fill"
        case .kaleidoscope: "square.grid.2x2.fill"
        case .snowflake: "snowflake"
        }
    }

    /// The small badge on the brush and stamp buttons.
    var badgeSymbolName: String {
        switch self {
        case .sides: "arrow.left.and.right"
        case .kaleidoscope: "arrow.up.and.down.and.arrow.left.and.right"
        case .snowflake: "snowflake"
        }
    }
}

/// How the brush lays paint down. The drawing page understands each raw value except marker, its default.
enum BrushStyle: String, CaseIterable, Identifiable {
    case marker
    case crayon
    case neon
    case dotted
    case magic
    case spray
    case watercolor
    case highlighter
    case chalk
    case dashed
    case sparkle

    var id: String { rawValue }

    var symbolName: String {
        switch self {
        case .marker: "paintbrush.pointed.fill"
        case .crayon: "pencil.tip"
        case .neon: "lightbulb.fill"
        case .dotted: "circle.dotted"
        case .magic: "wand.and.stars"
        case .spray: "aqi.medium"
        case .watercolor: "drop.halffull"
        case .highlighter: "highlighter"
        case .chalk: "scribble"
        case .dashed: "point.topleft.down.curvedto.point.bottomright.up"
        case .sparkle: "sparkles"
        }
    }

    var title: String {
        switch self {
        case .marker: String(localized: "Marker")
        case .crayon: String(localized: "Crayon")
        case .neon: String(localized: "Neon")
        case .dotted: String(localized: "Dotted")
        case .magic: String(localized: "Magic")
        case .spray: String(localized: "Spray")
        case .watercolor: String(localized: "Watercolor")
        case .highlighter: String(localized: "Highlighter")
        case .chalk: String(localized: "Chalk")
        case .dashed: String(localized: "Dashed")
        case .sparkle: String(localized: "Sparkle")
        }
    }
}

/// Shapes the stamp tool places. The drawing page has a matching outline for each raw value.
enum StampShape: String, CaseIterable, Identifiable {
    case star
    case heart
    case flower
    case sparkle
    case moon
    case cloud
    case bolt
    case paw
    case leaf
    case ladybug
    case balloon
    case umbrella
    case house
    case tree
    case teddy
    case gift
    case paperPlane
    case drop
    case bell
    case cake
    case sailboat
    case airplane
    case car
    case lightbulb
    case key
    case cup
    case rainbow
    case rainCloud
    case cat
    case dog
    /// One letter per stamp: the artist's name, or the alphabet.
    case letters
    /// Counts 1 to 10, one number per stamp.
    case numbers
    // Unlocked by stickers in the sticker book.
    case note
    case fish
    case gem
    case crown
    case sun
    case snowflake
    case flame
    case trophy
    case bird
    case gamepad
    case puzzle
    case wand
    case magnifier
    case palette
    case hexagon
    case seal
    case medal
    case envelope

    var id: String { rawValue }

    var symbolName: String {
        switch self {
        case .star: "star.fill"
        case .heart: "heart.fill"
        case .flower: "camera.macro"
        case .sparkle: "sparkle"
        case .moon: "moon.fill"
        case .cloud: "cloud.fill"
        case .bolt: "bolt.fill"
        case .paw: "pawprint.fill"
        case .leaf: "leaf.fill"
        case .ladybug: "ladybug.fill"
        case .balloon: "balloon.fill"
        case .umbrella: "umbrella.fill"
        case .house: "house.fill"
        case .tree: "tree.fill"
        case .teddy: "teddybear.fill"
        case .gift: "gift.fill"
        case .paperPlane: "paperplane.fill"
        case .drop: "drop.fill"
        case .bell: "bell.fill"
        case .cake: "birthday.cake.fill"
        case .sailboat: "sailboat.fill"
        case .airplane: "airplane"
        case .car: "car.fill"
        case .lightbulb: "lightbulb.fill"
        case .key: "key.fill"
        case .cup: "cup.and.saucer.fill"
        case .rainbow: "rainbow"
        case .rainCloud: "cloud.rain.fill"
        case .cat: "cat.fill"
        case .dog: "dog.fill"
        case .letters: "textformat.abc"
        case .numbers: "textformat.123"
        case .note: "music.note"
        case .fish: "fish.fill"
        case .gem: "diamond.fill"
        case .crown: "crown.fill"
        case .sun: "sun.max.fill"
        case .snowflake: "snowflake"
        case .flame: "flame.fill"
        case .trophy: "trophy.fill"
        case .bird: "bird.fill"
        case .gamepad: "gamecontroller.fill"
        case .puzzle: "puzzlepiece.fill"
        case .wand: "wand.and.stars"
        case .magnifier: "magnifyingglass"
        case .palette: "paintpalette.fill"
        case .hexagon: "hexagon.fill"
        case .seal: "seal.fill"
        case .medal: "medal.fill"
        case .envelope: "envelope.fill"
        }
    }

    var title: String {
        switch self {
        case .star: String(localized: "Star")
        case .heart: String(localized: "Heart")
        case .flower: String(localized: "Flower")
        case .sparkle: String(localized: "Sparkle")
        case .moon: String(localized: "Moon")
        case .cloud: String(localized: "Cloud")
        case .bolt: String(localized: "Lightning")
        case .paw: String(localized: "Paw Print")
        case .leaf: String(localized: "Leaf")
        case .ladybug: String(localized: "Ladybug")
        case .balloon: String(localized: "Balloon")
        case .umbrella: String(localized: "Umbrella")
        case .house: String(localized: "House")
        case .tree: String(localized: "Tree")
        case .teddy: String(localized: "Teddy Bear")
        case .gift: String(localized: "Gift")
        case .paperPlane: String(localized: "Paper Plane")
        case .drop: String(localized: "Raindrop")
        case .bell: String(localized: "Bell")
        case .cake: String(localized: "Birthday Cake")
        case .sailboat: String(localized: "Sailboat")
        case .airplane: String(localized: "Airplane")
        case .car: String(localized: "Car")
        case .lightbulb: String(localized: "Light Bulb")
        case .key: String(localized: "Key")
        case .cup: String(localized: "Cup")
        case .rainbow: String(localized: "Rainbow")
        case .rainCloud: String(localized: "Rain Cloud")
        case .cat: String(localized: "Cat")
        case .dog: String(localized: "Dog")
        case .letters: String(localized: "Letters")
        case .numbers: String(localized: "Numbers")
        case .note: String(localized: "Music Note")
        case .fish: String(localized: "Fish")
        case .gem: String(localized: "Gem")
        case .crown: String(localized: "Crown")
        case .sun: String(localized: "Sun")
        case .snowflake: String(localized: "Snowflake")
        case .flame: String(localized: "Flame")
        case .trophy: String(localized: "Trophy")
        case .bird: String(localized: "Bird")
        case .gamepad: String(localized: "Game Controller")
        case .puzzle: String(localized: "Puzzle Piece")
        case .wand: String(localized: "Magic Wand")
        case .magnifier: String(localized: "Magnifying Glass")
        case .palette: String(localized: "Paint Palette")
        case .hexagon: String(localized: "Hexagon")
        case .seal: String(localized: "Seal")
        case .medal: String(localized: "Medal")
        case .envelope: String(localized: "Love Letter")
        }
    }
}

extension StampShape {
    /// The sticker that unlocks this stamp; nil for the stamps everyone starts with.
    var unlockingSticker: Sticker? {
        switch self {
        case .note: .firstPicture
        case .fish: .animals
        case .gem: .fivePictures
        case .crown: .tenPictures
        case .sun: .threeDays
        case .snowflake: .sameAgain
        case .flame: .weekStar
        case .trophy: .fiftyPictures
        case .bird: .earlyBird
        case .gamepad: .weekendFun
        case .puzzle: .twentyDifferent
        case .wand: .magicMaker
        case .magnifier: .closeLook
        case .palette: .brushExplorer
        case .hexagon: .mirrorMaster
        case .seal: .stampFan
        case .medal: .hundredPictures
        case .envelope: .heartCollector
        default: nil
        }
    }

    /// The stamps the picker offers: the starting ones plus those the sticker book has unlocked.
    @MainActor
    static var available: [StampShape] {
        let earned = StickerBook.shared.earned
        return allCases.filter { $0.unlockingSticker.map(earned.contains) ?? true }
    }
}

enum ColoringPage: String, CaseIterable, Identifiable {
    case bear
    case cat
    case dog
    case elephant
    case butterfly
    case snail
    case lion
    case owl
    case rabbit
    case giraffe
    case dinosaur
    case fish
    case car
    case rocket
    case boat
    case train
    case plane
    case flower
    case tree
    case rainbow
    case sun
    case mushroom
    case apple
    case cupcake
    case banana
    case pear
    case cherries
    case peach
    case carrot
    case truck
    case scooter
    case ufo
    case moon
    case snow
    case clover
    case house
    case balloons
    case gift
    case icecream
    case robot
    case castle
    case snowman
    case mandala
    case shapes
    case ladybug
    case hotairballoon
    case turtle
    case penguin
    case pizza
    case kite
    case whale
    case bus
    case cactus
    case octopus
    case crown
    case umbrella
    case donut
    case bird
    case bee
    case tractor
    case frog
    case watermelon
    case treasure
    case mountains
    case firetruck
    case pig
    case helicopter
    case drum
    case fox
    case crab
    case lighthouse
    case strawberry
    case hedgehog
    case duck
    case sheep
    case cookies
    case submarine
    case guitar
    case volcano
    case beach
    case cow
    case bicycle
    case chick
    case cake
    case camping
    case unicorn
    case mouse
    case burger
    case panda
    case digger
    case dolphin
    case police
    case tiger
    case planets
    case hotdog
    case flowerpot
    case pancakes
    case snake
    case jellyfish
    case lollipops
    case koala
    case ambulance
    case fishbowl
    case grapes
    case stainedglass
    case quilt
    case pumpkin
    case ghost
    case christmastree
    case gingerbread
    case eastereggs
    case honeycomb
    case heartspattern
    case windmill
    case clock
    case trafficlight
    case icepop
    case sunflower
    case snowflake
    case caterpillar
    case rainyday
    case pencil
    case skateboard
    case birdhouse
    case taxi
    case mailbox
    case xylophone
    case starfish
    case trafficcone
    case friedegg
    case spider
    case leaf
    case smoothie
    case pie
    case sandcastle
    case crayons
    case motorbike
    case igloo
    case flag
    case paintpot
    case dragonfly
    case telescope
    case hotchocolate
    case valentine
    case easterbasket
    case seahorse
    case mitten
    case boots
    case beachball
    case anchor
    case dinoegg
    case piano
    case pineapple
    case slide
    case candy
    case bubbles
    case daisy
    case icecreamtruck
    case beehive
    case lemon
    case tulip
    case camera
    case partyhat
    case cheese
    case compass
    case hammer
    case wizardhat
    case alien
    case avocado
    case ferriswheel
    case lunchbox
    case backpack
    case soccerball
    case teapot
    case parachute
    case crescent
    case gnome
    case sundae
    case monkey
    case sunglasses
    case foxface
    case toothbrush
    case trophycup
    case surfboard
    case sled
    case bat
    case candycorn
    case stocking
    case wreath
    case fireworks
    case numbers
    case hi
    case bowtie
    case envelope
    case key
    case horse
    case zebra
    case hippo
    case crocodile
    case parrot
    case flamingo
    case swan
    case acorn
    case sandwich
    case ship
    case bulldozer
    case spaceship
    case santa
    case witch
    case dreidel
    case feather
    case waves
    case pottedplant
    case croissant
    case plum
    case peas
    case walrus
    case triceratops
    case squirrel
    case camel
    case deer
    case wolf
    case llama
    case donkey
    case dragon
    case pirate
    case trumpet
    case book
    case seesaw
    case suitcase
    case ant
    case bridge
    case goat
    case lightbulb
    case shoes
    // The Santa Edition.
    case santaclaus
    case reindeer
    case elf
    case santaworkshop
    case candycane
    case jinglebells
    case santacookies
    case santafriends
    case wavingsanta
    case santabunny
    case santapanda
    case robin
    case rockinghorse
    case ornament
    case angel
    case blank
    // Scenes to draw on: a few big parts to fill and lots of room.
    case meadow
    case sea
    case space
    case city
    case farm
    case garden
    case night
    /// Made on the device from the artist's name; only offered once a name is set.
    case myName
    /// A hand-made paper drawing, scanned in the grown-ups area. Each drawing names its scan in its state.
    case scanned

    var id: String { rawValue }

    var title: String {
        switch self {
        case .bear: String(localized: "Bear")
        case .cat: String(localized: "Cat")
        case .dog: String(localized: "Dog")
        case .elephant: String(localized: "Elephant")
        case .butterfly: String(localized: "Butterfly")
        case .snail: String(localized: "Snail")
        case .lion: String(localized: "Lion")
        case .owl: String(localized: "Owl")
        case .rabbit: String(localized: "Rabbit")
        case .giraffe: String(localized: "Giraffe")
        case .dinosaur: String(localized: "Dinosaur")
        case .fish: String(localized: "Fish")
        case .car: String(localized: "Car")
        case .rocket: String(localized: "Rocket")
        case .boat: String(localized: "Boat")
        case .train: String(localized: "Train")
        case .plane: String(localized: "Plane")
        case .flower: String(localized: "Flower")
        case .tree: String(localized: "Tree")
        case .rainbow: String(localized: "Rainbow")
        case .sun: String(localized: "Sun")
        case .mushroom: String(localized: "Mushroom")
        case .apple: String(localized: "Apple")
        case .cupcake: String(localized: "Cupcake")
        case .banana: String(localized: "Banana")
        case .pear: String(localized: "Pear")
        case .cherries: String(localized: "Cherries")
        case .peach: String(localized: "Peach")
        case .carrot: String(localized: "Carrot")
        case .truck: String(localized: "Dump Truck")
        case .scooter: String(localized: "Scooter")
        case .ufo: String(localized: "UFO")
        case .moon: String(localized: "Moon")
        case .snow: String(localized: "Snow Cloud")
        case .clover: String(localized: "Clover")
        case .house: String(localized: "House")
        case .balloons: String(localized: "Balloons")
        case .gift: String(localized: "Present")
        case .icecream: String(localized: "Ice Cream")
        case .robot: String(localized: "Robot")
        case .castle: String(localized: "Castle")
        case .snowman: String(localized: "Snowman")
        case .mandala: String(localized: "Mandala")
        case .shapes: String(localized: "Shapes")
        case .ladybug: String(localized: "Ladybug")
        case .hotairballoon: String(localized: "Hot Air Balloon")
        case .turtle: String(localized: "Turtle")
        case .penguin: String(localized: "Penguin")
        case .pizza: String(localized: "Pizza")
        case .kite: String(localized: "Kite")
        case .whale: String(localized: "Whale")
        case .bus: String(localized: "School Bus")
        case .cactus: String(localized: "Cactus")
        case .octopus: String(localized: "Octopus")
        case .crown: String(localized: "Crown")
        case .umbrella: String(localized: "Umbrella")
        case .donut: String(localized: "Donut")
        case .bird: String(localized: "Bird")
        case .bee: String(localized: "Bee")
        case .tractor: String(localized: "Tractor")
        case .frog: String(localized: "Frog")
        case .watermelon: String(localized: "Watermelon")
        case .treasure: String(localized: "Treasure Chest")
        case .mountains: String(localized: "Mountains")
        case .firetruck: String(localized: "Fire Truck")
        case .pig: String(localized: "Pig")
        case .helicopter: String(localized: "Helicopter")
        case .drum: String(localized: "Drum")
        case .fox: String(localized: "Fox")
        case .crab: String(localized: "Crab")
        case .lighthouse: String(localized: "Lighthouse")
        case .strawberry: String(localized: "Strawberries")
        case .hedgehog: String(localized: "Hedgehog")
        case .duck: String(localized: "Duck")
        case .sheep: String(localized: "Sheep")
        case .cookies: String(localized: "Cookies")
        case .submarine: String(localized: "Submarine")
        case .guitar: String(localized: "Guitar")
        case .volcano: String(localized: "Volcano")
        case .beach: String(localized: "Beach")
        case .cow: String(localized: "Cow")
        case .bicycle: String(localized: "Bicycle")
        case .chick: String(localized: "Chick")
        case .cake: String(localized: "Birthday Cake")
        case .camping: String(localized: "Camping")
        case .unicorn: String(localized: "Unicorn")
        case .mouse: String(localized: "Mouse")
        case .burger: String(localized: "Burger")
        case .panda: String(localized: "Panda")
        case .digger: String(localized: "Digger")
        case .dolphin: String(localized: "Dolphin")
        case .police: String(localized: "Police Car")
        case .tiger: String(localized: "Tiger")
        case .planets: String(localized: "Planets")
        case .hotdog: String(localized: "Hot Dog")
        case .flowerpot: String(localized: "Flower Pot")
        case .pancakes: String(localized: "Pancakes")
        case .snake: String(localized: "Snake")
        case .jellyfish: String(localized: "Jellyfish")
        case .lollipops: String(localized: "Lollipops")
        case .koala: String(localized: "Koala")
        case .ambulance: String(localized: "Ambulance")
        case .fishbowl: String(localized: "Fish Bowl")
        case .grapes: String(localized: "Grapes")
        case .stainedglass: String(localized: "Stained Glass")
        case .quilt: String(localized: "Patchwork Quilt")
        case .pumpkin: String(localized: "Pumpkin")
        case .ghost: String(localized: "Ghost")
        case .christmastree: String(localized: "Christmas Tree")
        case .gingerbread: String(localized: "Gingerbread")
        case .eastereggs: String(localized: "Easter Eggs")
        case .honeycomb: String(localized: "Honeycomb")
        case .heartspattern: String(localized: "Hearts")
        case .windmill: String(localized: "Windmill")
        case .clock: String(localized: "Clock")
        case .trafficlight: String(localized: "Traffic Light")
        case .icepop: String(localized: "Ice Pop")
        case .sunflower: String(localized: "Sunflower")
        case .snowflake: String(localized: "Snowflake")
        case .caterpillar: String(localized: "Caterpillar")
        case .rainyday: String(localized: "Rainy Day")
        case .pencil: String(localized: "Pencil")
        case .skateboard: String(localized: "Skateboard")
        case .birdhouse: String(localized: "Birdhouse")
        case .taxi: String(localized: "Taxi")
        case .mailbox: String(localized: "Mailbox")
        case .xylophone: String(localized: "Xylophone")
        case .starfish: String(localized: "Starfish")
        case .trafficcone: String(localized: "Traffic Cone")
        case .friedegg: String(localized: "Fried Egg")
        case .spider: String(localized: "Spider")
        case .leaf: String(localized: "Autumn Leaf")
        case .smoothie: String(localized: "Smoothie")
        case .pie: String(localized: "Cherry Pie")
        case .sandcastle: String(localized: "Sandcastle")
        case .crayons: String(localized: "Crayon Box")
        case .motorbike: String(localized: "Motorbike")
        case .igloo: String(localized: "Igloo")
        case .flag: String(localized: "Flag")
        case .paintpot: String(localized: "Paint Pot")
        case .dragonfly: String(localized: "Dragonfly")
        case .telescope: String(localized: "Telescope")
        case .hotchocolate: String(localized: "Hot Chocolate")
        case .valentine: String(localized: "Valentine Card")
        case .easterbasket: String(localized: "Easter Basket")
        case .seahorse: String(localized: "Seahorse")
        case .mitten: String(localized: "Mitten")
        case .boots: String(localized: "Rain Boots")
        case .beachball: String(localized: "Beach Ball")
        case .anchor: String(localized: "Anchor")
        case .dinoegg: String(localized: "Dino Egg")
        case .piano: String(localized: "Piano")
        case .pineapple: String(localized: "Pineapple")
        case .slide: String(localized: "Playground Slide")
        case .candy: String(localized: "Candy")
        case .bubbles: String(localized: "Bubbles")
        case .daisy: String(localized: "Daisy")
        case .icecreamtruck: String(localized: "Ice Cream Truck")
        case .beehive: String(localized: "Beehive")
        case .lemon: String(localized: "Lemon")
        case .tulip: String(localized: "Tulips")
        case .camera: String(localized: "Camera")
        case .partyhat: String(localized: "Party Hat")
        case .cheese: String(localized: "Cheese")
        case .compass: String(localized: "Compass")
        case .hammer: String(localized: "Hammer")
        case .wizardhat: String(localized: "Wizard Hat")
        case .alien: String(localized: "Alien")
        case .avocado: String(localized: "Avocado")
        case .ferriswheel: String(localized: "Ferris Wheel")
        case .lunchbox: String(localized: "Lunchbox")
        case .backpack: String(localized: "Backpack")
        case .soccerball: String(localized: "Soccer Ball")
        case .teapot: String(localized: "Teapot")
        case .parachute: String(localized: "Parachute")
        case .crescent: String(localized: "Sleepy Moon")
        case .gnome: String(localized: "Gnome")
        case .sundae: String(localized: "Ice Cream Sundae")
        case .monkey: String(localized: "Monkey")
        case .sunglasses: String(localized: "Sunglasses")
        case .foxface: String(localized: "Fox Face")
        case .toothbrush: String(localized: "Toothbrush")
        case .trophycup: String(localized: "Trophy Cup")
        case .surfboard: String(localized: "Surfboard")
        case .sled: String(localized: "Sled")
        case .bat: String(localized: "Bat")
        case .candycorn: String(localized: "Candy Corn")
        case .stocking: String(localized: "Christmas Stocking")
        case .wreath: String(localized: "Flower Wreath")
        case .fireworks: String(localized: "Fireworks")
        case .numbers: String(localized: "Numbers 1 2 3")
        case .hi: String(localized: "Hi!")
        case .bowtie: String(localized: "Bow Tie")
        case .envelope: String(localized: "Envelope")
        case .key: String(localized: "Key")
        case .horse: String(localized: "Horse")
        case .zebra: String(localized: "Zebra")
        case .hippo: String(localized: "Hippo")
        case .crocodile: String(localized: "Crocodile")
        case .parrot: String(localized: "Parrot")
        case .flamingo: String(localized: "Flamingo")
        case .swan: String(localized: "Swan")
        case .acorn: String(localized: "Acorn")
        case .sandwich: String(localized: "Sandwich")
        case .ship: String(localized: "Cruise Ship")
        case .bulldozer: String(localized: "Bulldozer")
        case .spaceship: String(localized: "Space Shuttle")
        case .santa: String(localized: "Santa's Sleigh")
        case .witch: String(localized: "Witch")
        case .dreidel: String(localized: "Dreidel")
        case .feather: String(localized: "Feather")
        case .waves: String(localized: "Ocean Waves")
        case .pottedplant: String(localized: "Houseplant")
        case .croissant: String(localized: "Croissants")
        case .plum: String(localized: "Plums")
        case .peas: String(localized: "Peas")
        case .walrus: String(localized: "Walrus")
        case .triceratops: String(localized: "Triceratops")
        case .squirrel: String(localized: "Squirrel")
        case .camel: String(localized: "Camel")
        case .deer: String(localized: "Deer")
        case .wolf: String(localized: "Wolf")
        case .llama: String(localized: "Llama")
        case .donkey: String(localized: "Donkey")
        case .dragon: String(localized: "Dragon")
        case .pirate: String(localized: "Pirate")
        case .trumpet: String(localized: "Trumpet")
        case .book: String(localized: "Book")
        case .seesaw: String(localized: "Seesaw")
        case .suitcase: String(localized: "Suitcase")
        case .ant: String(localized: "Ant")
        case .bridge: String(localized: "Bridge")
        case .goat: String(localized: "Goat")
        case .lightbulb: String(localized: "Light Bulb")
        case .shoes: String(localized: "Shoes")
        case .santaclaus: String(localized: "Santa Claus")
        case .reindeer: String(localized: "Reindeer")
        case .elf: String(localized: "Elf")
        case .santaworkshop: String(localized: "Santa's Workshop")
        case .candycane: String(localized: "Candy Cane")
        case .jinglebells: String(localized: "Jingle Bells")
        case .santacookies: String(localized: "Cookies for Santa")
        case .santafriends: String(localized: "Best Friends")
        case .wavingsanta: String(localized: "Waving Santa")
        case .santabunny: String(localized: "Santa Bunny")
        case .santapanda: String(localized: "Santa Panda")
        case .robin: String(localized: "Christmas Robin")
        case .rockinghorse: String(localized: "Rocking Horse")
        case .ornament: String(localized: "Christmas Ornament")
        case .angel: String(localized: "Angel")
        case .blank: String(localized: "Blank Page")
        case .meadow: String(localized: "Meadow")
        case .sea: String(localized: "Under the Sea")
        case .space: String(localized: "Outer Space")
        case .city: String(localized: "City")
        case .farm: String(localized: "Farm")
        case .garden: String(localized: "Garden")
        case .night: String(localized: "Night Sky")
        case .myName: String(localized: "My Name")
        case .scanned: String(localized: "My Own Drawing")
        }
    }
}

extension ColoringPage {
    /// Pictures added in the latest update. Their library tiles sparkle until someone colors them.
    /// Empty for the first release, where everything is new. Fill it with the next update's pages when shipping it.
    static let newInThisVersion: Set<ColoringPage> = []

    /// The blank page and the scenes: made for drawing, so they're left out of Surprise me and the page of the day.
    var isForDrawing: Bool {
        Self.pagesForDrawing.contains(self)
    }

    private static let pagesForDrawing: Set<ColoringPage> = [.blank, .meadow, .sea, .space, .city, .farm, .garden, .night, .myName, .scanned]

    private static let retiredPages: Set<ColoringPage> = [.spider, .bat, .witch, .elephant, .dog, .pig, .dinosaur, .dragonfly, .seahorse, .monkey, .foxface, .hippo, .crocodile, .triceratops, .candy, .unicorn, .alien, .pirate]

    /// Offered anywhere pages are listed: My Name needs a name first.
    var isAvailable: Bool {
        // Pages taken out of the app stay here so drawings already saved from them still open.
        guard !Self.retiredPages.contains(self) else { return false }
        // A scan is a drawing, not a page to pick: it's only opened from My Art.
        guard self != .scanned else { return false }
        return self != .myName || !PictureSignature.name.isEmpty
    }

    /// Hidden by a grown-up in Choose Pictures.
    var isHidden: Bool {
        HiddenPages.current.contains(self)
    }

    /// One picture a day gets a sun badge in the library: the same all day, a different one tomorrow.
    /// Every page gets a fixed score for each day and the highest wins, so an update that adds pages
    /// only changes the day's pick when a new page happens to score higher.
    static func pageOfTheDay(on date: Date = .now, calendar: Calendar = .current) -> ColoringPage {
        let hidden = HiddenPages.current
        // The library asks once per visible tile (and again for its banner), and every ask scores every page.
        // The answer only changes with the day, the calendar or the hidden pages, so the last one is kept.
        let day = calendar.ordinality(of: .day, in: .era, for: date) ?? 0
        let key = PageOfTheDayKey(day: day, calendar: calendar, hidden: hidden)
        if let cached = pageOfTheDayCache, cached.key == key { return cached.page }
        let page = computePageOfTheDay(on: date, calendar: calendar, day: day, hidden: hidden)
        pageOfTheDayCache = (key, page)
        return page
    }

    private struct PageOfTheDayKey: Equatable {
        let day: Int
        let calendar: Calendar
        let hidden: Set<ColoringPage>
    }

    private static var pageOfTheDayCache: (key: PageOfTheDayKey, page: ColoringPage)?

    private static func computePageOfTheDay(on date: Date, calendar: Calendar, day: Int, hidden: Set<ColoringPage>) -> ColoringPage {
        // Holidays get their own picture: the pumpkin on Halloween, the tree on Christmas Day,
        // the eggs on Easter Sunday, the hearts on Valentine's Day and the balloons on New Year's Day.
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        var holidayPick: ColoringPage?
        if parts.month == 10 && parts.day == 31 { holidayPick = .pumpkin }
        if parts.month == 12 && parts.day == 25 { holidayPick = .christmastree }
        if parts.month == 2 && parts.day == 14 { holidayPick = .heartspattern }
        if parts.month == 1 && parts.day == 1 { holidayPick = .balloons }
        if let year = parts.year, let easter = ColoringCategory.easterSunday(in: year, calendar: calendar),
           calendar.isDate(date, inSameDayAs: easter) {
            holidayPick = .eastereggs
        }
        if let holidayPick, !hidden.contains(holidayPick) { return holidayPick }
        return allCases
            .filter { !$0.isForDrawing && $0.isAvailable && !hidden.contains($0) }
            .max { dayScore($0.rawValue, day) < dayScore($1.rawValue, day) } ?? .bear
    }

    /// A hash of the page name and the day number: the same on every device and every launch,
    /// unlike Swift's own hashing, which changes each time the app starts.
    private static func dayScore(_ name: String, _ day: Int) -> UInt64 {
        var hash: UInt64 = 0xcbf29ce484222325
        for byte in Array("\(name)#\(day)".utf8) {
            hash ^= UInt64(byte)
            hash = hash &* 0x100000001b3
        }
        // SplitMix64's finisher, so that the next day's tiny change in the input shuffles the whole score.
        hash = (hash ^ (hash >> 30)) &* 0xbf58476d1ce4e5b9
        hash = (hash ^ (hash >> 27)) &* 0x94d049bb133111eb
        return hash ^ (hash >> 31)
    }
}

/// Pages a grown-up has hidden from the library, Surprise me, the page of the day and Siri.
/// Drawings already made of a hidden page stay in My Art. The blank page can't be hidden.
enum HiddenPages {
    static let key = "ColorBuddySwift.hiddenPages"

    static func pages(from raw: String) -> Set<ColoringPage> {
        if raw.isEmpty { return [] }
        // The library asks for every tile it draws (the page of the day, favorites, each group), so the
        // last answer is kept: the setting only changes in Choose Pictures.
        cacheLock.lock()
        defer { cacheLock.unlock() }
        if let cached, cached.raw == raw { return cached.pages }
        let pages = Set(raw.split(separator: ",").compactMap { ColoringPage(rawValue: String($0)) }.filter { $0 != .blank })
        cached = (raw, pages)
        return pages
    }

    private static let cacheLock = NSLock()
    private static var cached: (raw: String, pages: Set<ColoringPage>)?

    static func raw(for pages: Set<ColoringPage>) -> String {
        pages.map(\.rawValue).sorted().joined(separator: ",")
    }

    static var current: Set<ColoringPage> {
        pages(from: UserDefaults.standard.string(forKey: key) ?? "")
    }
}

enum ColoringCategory: String, CaseIterable, Identifiable {
    case animals
    case vehicles
    case nature
    case food
    case fun
    case holidays
    case draw

    var id: String { rawValue }

    var title: String {
        switch self {
        case .animals: String(localized: "Animals")
        case .vehicles: String(localized: "Vehicles")
        case .nature: String(localized: "Nature")
        case .food: String(localized: "Food")
        case .fun: String(localized: "Fun")
        case .holidays: String(localized: "Holidays")
        case .draw: String(localized: "Draw")
        }
    }

    var symbolName: String {
        switch self {
        case .animals: "pawprint.fill"
        case .vehicles: "car.2.fill"
        case .nature: "leaf.fill"
        case .food: "fork.knife"
        case .fun: "party.popper.fill"
        case .holidays: "gift.fill"
        case .draw: "pencil.and.scribble"
        }
    }

    var pages: [ColoringPage] {
        switch self {
        case .animals:
            [.bear, .panda, .koala, .cat, .butterfly, .bee, .ladybug, .snail, .lion, .tiger, .owl, .bird, .chick, .rabbit, .fox, .hedgehog, .mouse, .duck, .sheep, .cow, .giraffe, .turtle, .snake, .frog, .penguin, .fish, .whale, .dolphin, .octopus, .jellyfish, .crab, .caterpillar, .starfish, .dinoegg, .beehive, .horse, .zebra, .parrot, .flamingo, .swan, .walrus, .squirrel, .camel, .deer, .wolf, .llama, .donkey, .ant, .goat]
        case .vehicles:
            [.car, .police, .ambulance, .bus, .truck, .firetruck, .tractor, .digger, .rocket, .boat, .submarine, .train, .plane, .helicopter, .hotairballoon, .scooter, .bicycle, .ufo, .skateboard, .taxi, .trafficcone, .motorbike, .anchor, .icecreamtruck, .ship, .bulldozer, .spaceship]
        case .nature:
            [.flower, .flowerpot, .tree, .cactus, .rainbow, .mountains, .volcano, .lighthouse, .beach, .camping, .umbrella, .sun, .mushroom, .moon, .snow, .clover, .sunflower, .rainyday, .birdhouse, .leaf, .sandcastle, .boots, .beachball, .daisy, .tulip, .crescent, .wreath, .acorn, .feather, .waves, .pottedplant]
        case .food:
            [.apple, .banana, .pear, .cherries, .grapes, .watermelon, .strawberry, .peach, .carrot, .pizza, .burger, .hotdog, .donut, .pancakes, .cupcake, .cookies, .icecream, .lollipops, .icepop, .friedegg, .smoothie, .pie, .hotchocolate, .pineapple, .lemon, .cheese, .avocado, .sundae, .sandwich, .croissant, .plum, .peas]
        case .fun:
            [.kite, .house, .robot, .castle, .crown, .planets, .drum, .guitar, .fishbowl, .treasure, .shapes, .mandala, .stainedglass, .quilt, .honeycomb, .heartspattern, .windmill, .clock, .trafficlight, .pencil, .mailbox, .xylophone, .crayons, .flag, .paintpot, .telescope, .piano, .slide, .bubbles, .camera, .compass, .hammer, .wizardhat, .ferriswheel, .lunchbox, .backpack, .soccerball, .teapot, .parachute, .gnome, .sunglasses, .toothbrush, .trophycup, .surfboard, .numbers, .hi, .bowtie, .envelope, .key, .dragon, .trumpet, .book, .seesaw, .suitcase, .bridge, .lightbulb, .shoes]
        case .holidays:
            [.pumpkin, .ghost, .christmastree, .gingerbread, .eastereggs, .snowman, .gift, .cake, .balloons, .snowflake, .igloo, .heartspattern, .valentine, .easterbasket, .mitten, .partyhat, .sled, .candycorn, .stocking, .fireworks, .santa, .dreidel] + SantaEdition.pages
        case .draw:
            [.blank, .meadow, .sea, .space, .city, .farm, .garden, .night] + (ColoringPage.myName.isAvailable ? [.myName] : [])
        }
    }
}

extension ColoringCategory {
    /// The tab the library opens on: Holidays in the weeks before Halloween, Christmas, Valentine's Day and Easter,
    /// and on New Year's Day; Animals otherwise.
    static func opening(on date: Date = .now, calendar: Calendar = .current) -> ColoringCategory {
        let parts = calendar.dateComponents([.month, .day], from: date)
        guard let month = parts.month, let day = parts.day else { return .animals }
        var inSeason = (month == 10 && day >= 15) || (month == 12 && day <= 25) || (month == 1 && day == 1)
        // The two weeks up to Valentine's Day.
        if month == 2 && day <= 14 { inSeason = true }
        // And the two weeks before Easter, through Easter Monday.
        if let year = calendar.dateComponents([.year], from: date).year,
           let easter = easterSunday(in: year, calendar: calendar) {
            let today = calendar.startOfDay(for: date)
            let daysToEaster = calendar.dateComponents([.day], from: today, to: easter).day ?? 99
            if (-1...14).contains(daysToEaster) { inSeason = true }
        }
        // Not when a grown-up has hidden every holiday page.
        let hidden = HiddenPages.current
        return inSeason && holidays.pages.contains(where: { !hidden.contains($0) }) ? .holidays : .animals
    }

    /// Western Easter Sunday for a year (the Anonymous Gregorian algorithm).
    static func easterSunday(in year: Int, calendar: Calendar = .current) -> Date? {
        let a = year % 19, b = year / 100, c = year % 100
        let d = b / 4, e = b % 4, f = (b + 8) / 25, g = (b - f + 1) / 3
        let h = (19 * a + b - d - g + 15) % 30
        let i = c / 4, k = c % 4
        let l = (32 + 2 * e + 2 * i - h - k) % 7
        let m = (a + 11 * h + 22 * l) / 451
        let month = (h + l - 7 * m + 114) / 31
        let day = (h + l - 7 * m + 114) % 31 + 1
        return calendar.date(from: DateComponents(year: year, month: month, day: day))
    }
}

enum SVGColoringCommand: Equatable {
    case none
    case undo(Int)
    case redo(Int)
    case reset(Int)
    case zoomOut(Int)
    /// One keyboard zoom step in, or back out.
    case zoomIn(Int)
    case zoomOutStep(Int)
    case save(Int)
    case close(Int)
    case replay(Int)
    case stopReplay(Int)
    /// The parts with no fill yet blink.
    case showMissing(Int)
    /// Every part with no fill yet gets a color, as one undoable step.
    case magicFill(Int)
    /// The outlines take this "#RRGGBB" color, as one undoable step.
    case lineColor(Int, String)
    /// Color Together: fills from another device, as a JSON object of region id to paint.
    case remoteFills(Int, String)
}

/// From 7 in the evening to 6 in the morning the app's lavender turns into a night-sky blue,
/// a gentle hint that bedtime is near.
enum Evening {
    static let nightSky = Color(red: 0.20, green: 0.22, blue: 0.46)

    static func isEvening(_ date: Date = .now) -> Bool {
        let hour = Calendar.current.component(.hour, from: date)
        return hour >= 19 || hour < 6
    }

    /// The screens' backdrop color right now.
    static var backdrop: Color { isEvening() ? nightSky : .appLavender }
}

extension Color {
    /// A color from "#RRGGBB" (the # is optional), or nil for anything else.
    init?(hex: String) {
        let digits = hex.hasPrefix("#") ? String(hex.dropFirst()) : hex
        guard digits.count == 6, let value = UInt32(digits, radix: 16) else { return nil }
        self.init(
            red: Double((value >> 16) & 0xFF) / 255,
            green: Double((value >> 8) & 0xFF) / 255,
            blue: Double(value & 0xFF) / 255
        )
    }

    var hexString: String {
        let resolved = UIColor(self)
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        var alpha: CGFloat = 0
        resolved.getRed(&red, green: &green, blue: &blue, alpha: &alpha)

        // Extended-range colors can fall outside 0...1; clamp so the page always gets a valid #RRGGBB.
        func byte(_ component: CGFloat) -> Int {
            Int((min(max(component, 0), 1) * 255).rounded())
        }

        return String(format: "#%02X%02X%02X", byte(red), byte(green), byte(blue))
    }

    static let appLavender = Color(red: 0.44, green: 0.47, blue: 0.74)
    static let softOrange = Color(red: 1.00, green: 0.68, blue: 0.28)
    static let mutedGold = Color(red: 0.72, green: 0.52, blue: 0.20)
    static let paletteBlue = Color(red: 0.24, green: 0.48, blue: 0.96)
    static let palettePink = Color(red: 1.00, green: 0.49, blue: 0.76)
    static let palettePurple = Color(red: 0.60, green: 0.22, blue: 0.95)
    static let paletteYellow = Color(red: 1.00, green: 0.82, blue: 0.25)
    static let paletteGreen = Color(red: 0.25, green: 0.75, blue: 0.40)
    static let paletteOrange = Color(red: 1.00, green: 0.45, blue: 0.20)
    static let paletteRed = Color(red: 0.94, green: 0.24, blue: 0.22)
    static let paletteBrown = Color(red: 0.55, green: 0.33, blue: 0.16)
}
