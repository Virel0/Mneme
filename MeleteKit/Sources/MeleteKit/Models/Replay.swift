//
// Mneme is free software: you can redistribute it and/or modify it under the
// terms of the GNU General Public License as published by the Free Software
// Foundation, either version 3 of the License, or (at your option) any later
// version. See LICENSE.md.
//
// Copyright (c) 2026 Mneme contributors
//

import Foundation

/// A title as the replay and the rankings name it.
public struct BriefTitle: Codable, Hashable, Sendable {
    /// `movie` or `series`; books and albums have kinds of their own.
    public let kind: String
    public let id: Int
    public let title: String
    /// A book's authors or an album's artist.
    public let by: String?
    public let year: Int?
    public let poster: String?
}

/// A title and what it took of the year.
public struct ReplayTitle: Codable, Hashable, Sendable {
    public let title: BriefTitle
    public let minutes: Int
    /// Episodes finished of a series; 1 for a film finished, else 0.
    public let finished: Int
    /// The last day it was watched in the year (`2028-02-13`).
    public let lastOn: String
}

/// One year as a story of cards (Melete 0.17). The server gives the cards to
/// show and their order; every date and hour is on the clock asked with.
public struct YearReplay: Codable, Sendable {

    public struct Total: Codable, Sendable {
        public let minutes: Int
        /// Days with any time.
        public let days: Int
        /// Most time first.
        public let parts: [Part]
    }

    public struct Part: Codable, Sendable {
        /// `anime`, `movies` or `shows`.
        public let pastime: String
        public let minutes: Int
        public let finished: Int
        /// The first day on record, when that is in this year.
        public let since: String?
    }

    public struct Titles: Codable, Sendable {
        public let titles: [BriefTitle]
    }

    public struct Months: Codable, Sendable {
        /// January to December.
        public let minutes: [Int]
        /// 1 to 12.
        public let fullest: Int
    }

    public struct Hours: Codable, Sendable {
        /// By the hour of the day, from midnight.
        public let minutes: [Int]
        /// 0 to 23.
        public let fullest: Int
    }

    public struct Surprise: Codable, Sendable {
        /// `episodes_in_a_day`, `long_sitting` or `busiest_day`.
        public let what: String
        public let date: String
        /// Episodes for `episodes_in_a_day`, else minutes.
        public let amount: Int
        public let title: BriefTitle?
    }

    public struct LastYear: Codable, Sendable {
        /// The biggest change first.
        public let parts: [Change]
    }

    public struct Change: Codable, Sendable {
        public let pastime: String
        public let minutes: Int
        /// In the year before, up to the same day while this one isn't over.
        public let lastMinutes: Int
    }

    public struct Summary: Codable, Sendable {
        public let minutes: Int
        public let days: Int
        public let parts: [SummaryPart]
    }

    public struct SummaryPart: Codable, Sendable {
        public let pastime: String
        public let minutes: Int
        public let top: ReplayTitle?
    }

    public let year: Int
    public let story: String
    /// Whether the year has ended; until then its figures are the year so far.
    public let over: Bool
    /// Every year with anything in it, oldest first.
    public let years: [Int]
    /// The cards to show, in order; empty with too little in the year.
    public let cards: [String]
    public let total: Total?
    /// Which took the most time? The answer is `top`.
    public let guess: Titles?
    public let top: ReplayTitle?
    public let topFive: [ReplayTitle]?
    public let months: Months?
    public let hours: Hours?
    public let surprise: Surprise?
    public let lastYear: LastYear?
    /// The titles of the year ranked highest.
    public let ranked: Titles?
    public let summary: Summary?
}

public extension MeleteClient {

    /// The viewer's year of films, shows and anime. `clock` covers the year
    /// before too, for the comparison with it.
    func replay(year: Int, clock: ViewingClock) async throws(MeleteError) -> YearReplay {
        try await send(Endpoint(
            .get,
            "api/v1/me/replay",
            query: [URLQueryItem(name: "year", value: String(year)), URLQueryItem(name: "story", value: "watching")] + clock.query
        ))
    }
}
