import Foundation

/// What would fit now, from what was listened to at this hour before.
struct Guess: Equatable {
    enum Part: String, CaseIterable {
        case night, morning, day, evening

        init(hour: Int) {
            self = switch hour {
            case ..<5: .night
            case ..<12: .morning
            case ..<18: .day
            default: .evening
            }
        }
    }

    var part: Part
    var weekend: Bool
    /// The artists that carried such hours, the heaviest first.
    var artists: [String]
    /// How many listens it rests on, and whether they are of this part of
    /// such days ("exact"), of this part of any day, or of any time.
    var listens: Int
    var basis: String

    /// The id of the vibe a guess plays as; it is not among the saved ones.
    static let moodID = "guess"

    /// "Wednesday evening": the day and the part of it.
    func title(at date: Date = Date()) -> String {
        let day = DateFormatter()
        day.dateFormat = "EEEE"
        day.locale = Locale(identifier: "en_US")
        let part = switch self.part {
        case .night: "night"
        case .morning: "morning"
        case .day: "afternoon"
        case .evening: "evening"
        }
        return "\(day.string(from: date))\n\(part)."
    }

    /// One line over a track that waits: "Thursday morning · your usual".
    func cap(at date: Date = Date()) -> String {
        let why = switch basis {
        case "exact": "your usual"
        case "part": "this time of day"
        default: "your most played"
        }
        let when = title(at: date).replacingOccurrences(of: "\n", with: " ").replacingOccurrences(of: ".", with: "")
        return "\(when) · \(why)"
    }

    /// Why this: the artists it rests on, and how sure it is.
    var reason: String {
        guard !artists.isEmpty else { return "Liked Music, shuffled." }
        let names = artists.prefix(3).joined(separator: ", ") + "."
        return switch basis {
        case "exact": "\(names) Your usual at this hour."
        case "part": "\(names) What you play at this time of day."
        default: "\(names) What you play most."
        }
    }

    /// A listen counts by its minutes, less as it gets older; a track
    /// passed over in its first half-minute counts against its artist, a
    /// liked one counts more.
    static func make(at date: Date = Date(), from plays: [Play], calendar: Calendar = .current) -> Guess {
        let part = Part(hour: calendar.component(.hour, from: date))
        let weekend = calendar.isDateInWeekend(date)
        func matches(_ play: Play, exact: Bool) -> Bool {
            Part(hour: calendar.component(.hour, from: play.started)) == part
                && (!exact || calendar.isDateInWeekend(play.started) == weekend)
        }
        let exact = plays.filter { matches($0, exact: true) }
        let samePart = plays.filter { matches($0, exact: false) }
        let (pool, basis) = exact.count >= Tuning.guessEnoughListens ? (exact, "exact")
            : samePart.count >= Tuning.guessEnoughListens ? (samePart, "part") : (plays, "all")

        var weight: [String: Double] = [:]
        for play in pool where !play.artist.isEmpty {
            let age = date.timeIntervalSince(play.started) / 86_400
            let fresh = pow(0.5, max(age, 0) / Tuning.guessHalfLifeDays)
            let passed = play.end == "next" && play.seconds < Tuning.passedOverSeconds
            let minutes = passed ? -Tuning.passedOverPenaltyMinutes : min(play.seconds, 600) / 60
            weight[play.artist, default: 0] += minutes * fresh * (play.liked ? Tuning.likedWeight : 1)
        }
        let artists = weight.filter { $0.value > 0 }.sorted { ($0.value, $1.key) > ($1.value, $0.key) }
            .prefix(Tuning.guessArtists).map(\.key)
        return Guess(part: part, weekend: weekend, artists: artists, listens: pool.count, basis: basis)
    }
}
