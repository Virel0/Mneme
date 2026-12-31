//
// Mneme is free software: you can redistribute it and/or modify it under the
// terms of the GNU General Public License as published by the Free Software
// Foundation, either version 3 of the License, or (at your option) any later
// version. See LICENSE.md.
//
// Copyright (c) 2026 Mneme contributors
//

import Foundation

/// The kinds of watching that have stats and a ranking of their own.
public enum WatchedKind: String, Codable, CaseIterable, Hashable, Sendable {
    case movies
    case shows
    case anime
}

/// What was watched of one kind over a stretch of time (Melete 0.17).
/// Minutes are whole; every date is on the clock asked with.
public struct WatchStats: Codable, Sendable {

    public struct Day: Codable, Hashable, Sendable {
        /// `2028-02-13`.
        public let date: String
        public let minutes: Int
    }

    public struct Month: Codable, Hashable, Sendable {
        /// `2028-02`.
        public let month: String
        public let minutes: Int
    }

    public struct Title: Codable, Hashable, Sendable {
        public let kind: TitleKind
        public let id: Int
        public let title: String
        public let year: Int?
        public let poster: String?
    }

    public struct Run: Codable, Sendable {
        public let date: String
        public let episodes: Int
        public let title: Title
    }

    public struct TopTitle: Codable, Sendable {
        public let title: Title
        public let minutes: Int
        /// Episodes finished in the period; 1 or 0 for a film.
        public let finished: Int
    }

    public struct Share: Codable, Hashable, Sendable {
        public let name: String
        public let minutes: Int
    }

    public struct Decade: Codable, Hashable, Sendable {
        /// Its first year.
        public let decade: Int
        public let minutes: Int
    }

    public let minutes: Int
    /// Different films and series.
    public let titles: Int
    /// Different films and episodes begun.
    public let started: Int
    /// Different films and episodes watched to the end, or marked watched.
    public let finished: Int
    /// Finished in the period, and before.
    public let again: Int
    /// Each day with any time, oldest first.
    public let days: [Day]
    /// Each month with any time, oldest first.
    public let months: [Month]
    public let busiestDay: Day?
    /// The most episodes of one series in a day; nil when no day had two.
    public let longestRun: Run?
    /// Most time first, as every list under it but the decades.
    public let topTitles: [TopTitle]
    public let genres: [Share]
    public let studios: [Share]
    public let directors: [Share]
    public let cast: [Share]
    /// By when the titles came out, oldest first.
    public let decades: [Decade]
    /// By the language of the audio, as the player gave its code.
    public let audio: [Share]
}

public extension MeleteClient {

    /// What the viewer watched of a kind in a period, with this many of each
    /// top list.
    func watchStats(
        of kind: WatchedKind,
        in span: StatsPeriod.Span,
        limit: Int,
        now: Date = .now
    ) async throws(MeleteError) -> WatchStats {
        var query = [URLQueryItem(name: "kind", value: kind.rawValue), URLQueryItem(name: "limit", value: String(limit))]
        if let from = span.from {
            query.append(URLQueryItem(name: "from", value: String(Int(from.timeIntervalSince1970))))
        }
        if let to = span.to {
            query.append(URLQueryItem(name: "to", value: String(Int(to.timeIntervalSince1970))))
        }
        return try await send(Endpoint(.get, "api/v1/me/stats/watching", query: query + span.clock(now: now).query))
    }
}
