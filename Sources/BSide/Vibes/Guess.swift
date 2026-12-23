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
