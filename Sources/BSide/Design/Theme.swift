import SwiftUI

/// The tokens from DESIGN.md. Screens take colours, type, spacing, radii and
/// sizes from here and nowhere else; scripts/check-design.sh enforces it.
///
/// Type, spacing, radii and sizes are multiplied by `scale`: 1 at the
/// Small size, 1.15 at Medium, 1.3 at Large (Settings, Appearance).
/// Colours, opacities, ratios and timings are not.
enum Theme {
    /// Set by WindowSize before the window is built again; see UISize.
    static var scale: CGFloat = UISize.currentScale

    /// Semantic colours. Light and dark values live in the asset catalog
    /// (Assets.xcassets/Colors) and follow the system appearance.
    enum Colors {
        static let bg = Color("bg")
        static let surface = Color("surface")
        static let text = Color("text")
        static let textMuted = Color("textMuted")
        static let border = Color("border")
        static let controlBorder = Color("controlBorder")
        /// Small shapes only: indicator, current dot, progress. Never a fill.
        static let accent = Color("accent")
        /// Orange text and small icons; readable on `bg` in both themes.
        static let accentText = Color("accentText")
        /// What sits on an accent shape.
        static let accentOn = Color("accentOn")
        /// White on an accent shape: only the chosen Explore search kind, by
        /// the owner's choice (3.0:1, so semibold and never small).
        static let accentOnWhite = Color.white
        static let record = Color("record")
        static let recordGroove = Color("recordGroove")
        /// The one shadow, under large artwork. Black in both themes.
        static let shadow = Color.black
        /// Text and marks on a Vibe tile's gradient, in both themes.
        static let onVibe = Color.white
        /// The progress bar's knob, as the system's sliders have it.
        static let knob = Color.white
        static let danger = Color.red
        static let success = Color.green
    }

    /// The one-screen look (docs/plans/one-screen.md): two colours and
    /// nothing between them. Ink on paper; in the dark theme the paper is
    /// black and the ink white.
    enum Mono {
        static let paper = Color(nsColor: NSColor(name: nil) { $0.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? .black : .white })
        static let ink = Color(nsColor: NSColor(name: nil) { $0.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? .white : .black })

        /// The line that says what B-Side would put on.
        static var statement: Font { .system(size: 54 * scale, weight: .heavy) }
        static var title: Font { .system(size: 24 * scale, weight: .heavy) }
        static var row: Font { .system(size: 16 * scale, weight: .bold) }
        static var body: Font { .system(size: 15 * scale) }
        /// Small capitals in the fixed-width face: times, labels, keys.
        static var cap: Font { .system(size: 11.5 * scale, weight: .medium, design: .monospaced) }
        static var control: Font { .system(size: 15 * scale, weight: .medium, design: .monospaced) }
        /// A symbol next to small capitals: their size, a step heavier, so
        /// its strokes weigh what the letters' do.
        static var glyph: Font { .system(size: 11 * scale, weight: .bold) }
        /// Between a symbol and its word.
        static var glyphGap: CGFloat { 6 * scale }
        /// The symbols under the track: the three in the middle, and the rest.
        static var transport: Font { .system(size: 17 * scale, weight: .bold) }
        static var icon: Font { .system(size: 13 * scale, weight: .bold) }
        static var iconTarget: CGFloat { 28 * scale }
        static let iconHover: Double = 1.12
        /// A key drawn as a key: a square of rule around its sign.
        static var key: CGFloat { 18 * scale }
        static var keyGlyph: Font { .system(size: 9.5 * scale, weight: .bold) }
        static let statementTracking: CGFloat = -1.6
        static let titleTracking: CGFloat = -0.5
        static let capTracking: CGFloat = 0.7
        static let statementLeading: CGFloat = -6
        /// The statement may shrink to this to fit a long day's name.
        static let statementShrink: CGFloat = 0.6
        static let titleShrink: CGFloat = 0.75

        static var margin: CGFloat { 22 * scale }
        static var play: CGFloat { 124 * scale }
        /// The square that marks a stop in Tune.
        static var knob: CGFloat { 14 * scale }
        /// How small the Play disc is as it comes and goes.
        static let playLeaves: CGFloat = 0.6
        /// Paper around the Play disc where it lies on a cover.
        static var playRing: CGFloat { 8 * scale }
        static var playGlyph: CGFloat { 44 * scale }
        static var rule: CGFloat { 1 }
        static var progress: CGFloat { 2 }
        static var progressDone: CGFloat { 4 }
        static var rowPadding: CGFloat { 12 * scale }
        /// How far a marked row's ink reaches past the words, each side.
        static var rowBleed: CGFloat { 8 * scale }
        static var controlsHeight: CGFloat { 44 * scale }

        // Motion: small, quick, never in the way.
        /// Lines of the launch screen rise in one after another.
        static let riseOffset: CGFloat = 10
        static let riseDuration: Double = 0.45
        static let riseStagger: Double = 0.07
        static let hoverScale: Double = 1.04
        static let pressScale: Double = 0.94
        /// A row's arrow moves this far under the pointer.
        static let arrowNudge: CGFloat = 4
        /// The controls come and go with the pointer.
        static let controls: Double = 0.18
        /// How long they stay after the pointer has left.
        static let controlsLinger: Double = 1.2
    }

    /// Type roles. The macOS text styles' sizes (26, 15, 13, 12, 11), so
    /// Compact looks exactly like the system styles.
    enum Text {
        static var display: Font { .system(size: 26 * scale, weight: .bold) }
        static var title: Font { .system(size: 15 * scale, weight: .semibold) }
        static var body: Font { .system(size: 13 * scale) }
        static var label: Font { .system(size: 12 * scale, weight: .medium) }
        static var caption: Font { .system(size: 11 * scale) }
    }

    enum Space {
        static var xxs: CGFloat { (4) * scale }
        static var xs: CGFloat { (8) * scale }
        static var s: CGFloat { (12) * scale }
        static var m: CGFloat { (16) * scale }
        static var l: CGFloat { (24) * scale }
        static var xl: CGFloat { (32) * scale }
    }

    enum Radius {
        /// The sleeve: near-square, as a real one.
        static var sleeve: CGFloat { (3) * scale }
        static var s: CGFloat { (6) * scale }
        static var m: CGFloat { (12) * scale }
        /// Inside a radius-m panel, 4 in: the corners stay concentric.
        static var nested: CGFloat { m - Space.xxs }
    }

    enum Size {
        /// The window's least size.
        static var window: CGSize { CGSize(width: windowBase.width * scale, height: windowBase.height * scale) }
        /// Where it starts: room for Up Next and a few more rows.
        static var windowStart: CGSize { CGSize(width: 432 * scale, height: 600 * scale) }
        /// The window drags to any size up to twice the least, in either direction.
        static var windowMax: CGSize { CGSize(width: window.width * 2, height: window.height * 2) }
        static let windowBase = CGSize(width: 320, height: 440)
        /// The system's title bar; the bar with the page tabs grows with the
        /// size, the system's does not.
        static let titleBar: CGFloat = 28
        /// From the window's edge to where a title starts, past the three
        /// window buttons.
        static let trafficLights: CGFloat = 76
        static var tabBar: CGFloat { titleBar * scale }
        static var pageDotTarget: CGFloat { (24) * scale }
        static var pageTabTarget: CGFloat { (28) * scale }
        /// The Playlists page's bar under the title bar: one line, the
        /// compact filled button with 6 above and below.
        static var pageBar: CGFloat { (36) * scale }
        /// The line along the bottom of Now Playing with the source and the
        /// output device.
        static var sourceBar: CGFloat { (32) * scale }
        /// The bar over Google's sign-in page, in place of a title bar.
        static var signInBar: CGFloat { (56) * scale }
        /// Google's sign-in page fits its narrow layout in this.
        static let signInPanel = CGSize(width: 480, height: 680)
        /// Two columns inside the window padding, with one gutter.
        /// A tile's least width: two in the window at its least size. In a
        /// wider window the tiles grow, then a third column comes.
        static var tileWidth: CGFloat { (window.width - 2 * Space.m - Space.s) / 2 }
        static var tileHeight: CGFloat { (96) * scale }
        static var editorWidth: CGFloat { (300) * scale }
        static var artworkSmall: CGFloat { (36) * scale }
        /// The strip's artwork fills the panel, 4 in from its edges.
        static var artworkStrip: CGFloat { stripHeight - 2 * Space.xxs }
        static var artworkLarge: CGFloat { (160) * scale }
        /// Explore: an album's or artist's picture on its page, and the
        /// tiles in an artist's rows.
        static var cover: CGFloat { (96) * scale }
        /// How far the record shows from behind the large artwork.
        static var recordPeek: CGFloat { (48) * scale }
        static let recordInSleeve: CGFloat = 0.97   // a 12-inch record in its 12 3/8-inch sleeve
        /// Parts of the record as a share of its diameter, so it draws the
        /// same at 36 and at 160.
        static let recordLabelRatio: CGFloat = 0.35
        static let recordHoleRatio: CGFloat = 0.04
        static let recordGrooveStep: CGFloat = 0.045
        static var rowHeight: CGFloat { (44) * scale }
        static var stripHeight: CGFloat { (44) * scale }
        /// A strip at least this wide has Previous and Like as well.
        static var stripWide: CGFloat { (400) * scale }
        static var transportTarget: CGFloat { (32) * scale }
        static var transportGlyph: CGFloat { (15) * scale }
        static var playGlyph: CGFloat { (22) * scale }
        /// Pause at 15 has 60% of the ink of Next at 15; at 18 they weigh alike.
        static var stripPlayGlyph: CGFloat { (18) * scale }
        /// Every element of the transport row: the capsule and the circles.
        static var transportBar: CGFloat { (40) * scale }
        /// Like and Lyrics over the album cover.
        static var artworkAction: CGFloat { (48) * scale }
        /// The hover shape stops this short of the button's edge.
        static var hoverInset: CGFloat { (2) * scale }
        /// The shadow under an icon button's raised capsule.
        static var buttonShadow: CGFloat { (3) * scale }
        /// The search field's ring while it has the keyboard.
        static var focusRing: CGFloat { (2) * scale }
        static var volumeGlyph: CGFloat { (20) * scale }
        static var volumeSlider: CGFloat { (120) * scale }
        /// The progress bar: its line, its knob, how tall it is to the
        /// pointer, and the room a time label takes beside it.
        static var progressLine: CGFloat { (4) * scale }
        /// The hairline above Now Playing's bottom line.
        static let hairline: CGFloat = 1
        static var progressKnob: CGSize { CGSize(width: 20 * scale, height: 12 * scale) }
        static var progressTarget: CGFloat { (20) * scale }
        static var progressTick: CGFloat { (2) * scale }
        static var timeLabel: CGFloat { (36) * scale }
        static let settingsWidth: CGFloat = 460
        /// Settings' least height, for a short pane on any screen.
        static let settingsMinHeight: CGFloat = 200
        static var menuWidth: CGFloat { (260) * scale }
        static let logHeight: CGFloat = 200
        static let avatar: CGFloat = 40
        /// The app icon in Settings, General, About; a setting's icon.
        static let aboutIcon: CGFloat = 56
        static let settingIcon: CGFloat = 22
        /// Symbol sizes for the largest and smallest glyphs. Everything else
        /// takes its size from the text style next to it.
        static var emptyGlyph: CGFloat { (28) * scale }
        /// Skeleton rows match the rows they stand for: a `body` title line
        /// and a `caption` line under it, their middles where the text's are.
        static var skeletonLine: CGFloat { (10) * scale }
        static var skeletonCaptionLine: CGFloat { (8) * scale }
        static var skeletonGap: CGFloat { (5.5) * scale }
        static var skeletonTitle: CGFloat { (160) * scale }
        static var skeletonCaption: CGFloat { (120) * scale }
        /// A Vibe tile's large faded symbol and the glow in its light corner.
        static var vibeMark: CGFloat { tileHeight * 0.8 }
        static var vibeGlow: CGFloat { tileHeight * 1.1 }
        static var vibeShadow: CGFloat { (8) * scale }
        /// The sleeves fanned out behind the sign-in screen's record, and their glyph.
        static var signInSleeve: CGFloat { (132) * scale }
        static var signInSleeveGlyph: CGFloat { (15) * scale }
        /// The sign-in screen's own button, and how wide its lines of text run.
        static var prominentButton: CGFloat { (220) * scale }
        static var signInText: CGFloat { (300) * scale }
        /// The search kinds' segments, and how far the pill stands inside its track.
        static var segmentHeight: CGFloat { (24) * scale }
        /// A like's burst: the ring's line and how far it grows (times the
        /// heart), the small hearts' size and how far they fly.
        static var likeRing: CGFloat { (2) * scale }
        static let likeRingGrowth: CGFloat = 1.1
        static var likeSpark: CGFloat { (8) * scale }
        static var likeSparkReach: CGFloat { (27) * scale }
        static var segmentInset: CGFloat { (2) * scale }
        /// An artist's photo at the head of their page.
        static var artistPhoto: CGFloat { (128) * scale }
        /// How far below a page's header its wash of the artwork's colour runs.
        static var headerWashTail: CGFloat { (48) * scale }
        /// The letter spacing of a page's kind ("ARTIST").
        static let kindTracking: CGFloat = 0.8
        /// The light ring around an artist's photo.
        static var photoRing: CGFloat { (3) * scale }
        /// The screens without music (StageLayout): the stage's height (the
        /// record and the sleeve above it), the actions' room (the wide
        /// button and a quiet one under it), the lines' width, and how far
        /// the stage shrinks in a short window.
        static var stage: CGFloat { artworkLarge + signInSleeve * 0.2 }
        static var stageActions: CGFloat { (76) * scale }
        static var stageText: CGFloat { (300) * scale }
        static let stageCompact: CGFloat = 0.8
        /// An empty state's symbol and the circle around it.
        static var stageGlyph: CGFloat { (48) * scale }
        static var stageCircle: CGFloat { (128) * scale }
        /// The sign-in screen's slides: how far one moves in, the dots, and
        /// the pictures' parts.
        static var slideShift: CGFloat { (40) * scale }
        /// The light that runs across a view while it waits, against the view's width.
        static let shimmerBand: CGFloat = 0.35
        static var slideDot: CGFloat { (6) * scale }
        static var slideDotActive: CGFloat { (18) * scale }
        static var slideWidth: CGFloat { (256) * scale }
        static var slideTile: CGSize { CGSize(width: 124 * scale, height: 64 * scale) }
        static var slideSleeve: CGFloat { (140) * scale }
        static var slideGlyph: CGFloat { (40) * scale }
        static var slideMenuBar: CGFloat { (24) * scale }
        static var slideMenu: CGFloat { (180) * scale }
        /// The colour choices in the Vibe editor.
        static var swatch: CGFloat { (18) * scale }
        static let currentRing: CGFloat = 2
    }

    /// The artwork colour behind Now Playing: how much of it shows over
    /// `bg`, and the range it is kept in.
    enum Tint {
        static let opacity: Double = 0.38
        static let minSaturation: CGFloat = 0.30
        static let minBrightness: CGFloat = 0.40
        static let maxBrightness: CGFloat = 0.80
    }

    enum Shadow {
        /// The only shadow in the app, under large artwork.
        static var artworkRadius: CGFloat { 12 * scale }
        static var artworkY: CGFloat { 6 * scale }
        static let artworkOpacity: Double = 0.25
    }

    enum Opacity {
        static let pressed: Double = 0.7
        /// The source's colour over the glass of Now Playing's bottom line:
        /// a wash that is this strong under the rule and fades to nothing
        /// at the window's edge, and the rule above it.
        static let sourceWash: Double = 0.14
        static let sourceRule: Double = 0.25
        /// The dark veil over the album cover while its actions show.
        static let scrim: Double = 0.45
        /// The hover circle under icon buttons, in the text colour.
        static let hover: Double = 0.08
        /// Icon buttons as keys (PressableStyle): the light capsule under
        /// the pointer, in light and dark mode, its shadow, and the shade
        /// of the text colour it sinks to while pressed.
        static let buttonRaised: Double = 0.7
        static let buttonRaisedDark: Double = 0.12
        static let buttonShadow: Double = 0.12
        static let buttonSunk: Double = 0.12
        static let disabled: Double = 0.35
        static let groove: Double = 0.18
        /// The light on the record's surface, which makes its turning visible.
        static let sheen: Double = 0.22
        static let skeletonDim: Double = 0.5
        /// The volume slider's orange at the lowest volume; it reaches full
        /// strength at 100%.
        static let volumeFloor: Double = 0.3
        /// The notes drifting behind an empty Explore: barely there.
        static let decoration: Double = 0.12
        /// The progress bar's empty line, in the text colour; its filled part
        /// in a light accent, full under the pointer.
        static let progressTrack: Double = 0.14
        static let progressRest: Double = 0.45
        /// A Vibe tile: its faded symbol, the glow in the light corner, the
        /// shade under its name, the glass edge from top to bottom, the
        /// subtitle, and the coloured shadow under it.
        static let vibeMark: Double = 0.16
        static let vibeGlow: Double = 0.7
        static let vibeShade: Double = 0.22
        static let vibeEdgeTop: Double = 0.45
        static let vibeEdgeBottom: Double = 0.08
        static let vibeSubtitle: Double = 0.8
        static let vibeShadow: Double = 0.35
        /// The sign-in screen: the record's shadow over the sleeves, and the
        /// wash of Ember from the top.
        static let signInShadow: Double = 0.3
        static let signInWash: Double = 0.22
        /// The search kinds' track, and the raised pill's shadow.
        static let segmentTrack: Double = 0.07
        static let segmentShadow: Double = 0.18
        /// The ring around an artist's photo, in the page's colour.
        static let photoRing: Double = 0.7
        /// The soft circle behind an empty state's symbol, top and bottom.
        static let stageCircleTop: Double = 0.18
        static let stageCircleBottom: Double = 0.06
        /// The slides: the dots not shown, the lines not sung, the sleeve's glyph.
        static let slideDot: Double = 0.35
        /// How far a waiting view fades at the low of its breath (Reduce Motion).
        static let shimmerBreath: Double = 0.5
        /// The light across a cover: white, not so strong as to wash it out.
        static let shimmerOnCover: Double = 0.6
        static let slideLyric: Double = 0.7
        static let slideGlyph: Double = 0.85
    }

    enum Motion {
        /// A Vibe tile rises a little under the pointer and dips when pressed.
        static let tileHover: Double = 1.03
        static let tilePress: Double = 0.96
        static let feedback: Double = 0.15
        /// An icon button pressed: its glyph squeezed to this, quickly, and
        /// back on release with a spring that overshoots a little.
        static let buttonPress: Double = 0.84
        static let buttonDown: Double = 0.08
        static let buttonSpring: Double = 0.3
        static let buttonBounce: Double = 0.5
        static let tooltipDelay: Double = 1.5
        static let page: Double = 0.3
        /// The sign-in screen's sleeves fanning out, after a beat.
        static let signInFan: Double = 0.9
        static let signInFanDelay: Double = 0.15
        /// The sign-in slides: how long each shows, the change between two,
        /// and how long a line of the lyrics picture is sung.
        static let slideSeconds: Double = 5
        /// How long a like's burst lasts.
        static let likeBurst: Double = 0.7
        /// One pass of the light across a waiting view, and its frame rate.
        static let shimmerPeriod: Double = 1.4
        static let shimmerFrameRate: Double = 30
        static let slideChange: Double = 0.5
        static let slideLyricLine: Double = 1.6
        /// A tab changes the page at once, and the page fades in.
        static let pageFadeIn: Double = 0.15
        /// Half a cycle of a skeleton's breathing.
        static let breathe: Double = 0.9
        /// One turn of the record; how it stops: the time, how far it runs
        /// on (radians), and how far it rolls back from there.
        static let recordTurn: Double = 4
        static let recordStop: Double = 0.7
        /// The record sliding into or out of the sleeve.
        static let recordSlide: Double = 0.5
        /// The background taking a new track's colour.
        static let tintChange: Double = 0.6
        static let recordOvershoot: Double = 0.18
        static let recordRollback: Double = 0.05
        /// The strip's title, when it does not fit: points per second, the
        /// pause before each pass, and the share of the width that fades at an edge.
        static let marqueeSpeed: Double = 24
        static let marqueePause: Double = 2
        static let marqueeFade: Double = 0.12
    }
}
