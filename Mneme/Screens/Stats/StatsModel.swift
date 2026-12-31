//
// Mneme is free software: you can redistribute it and/or modify it under the
// terms of the GNU General Public License as published by the Free Software
// Foundation, either version 3 of the License, or (at your option) any later
// version. See LICENSE.md.
//
// Copyright (c) 2026 Mneme contributors
//

import Foundation
import MeleteKit
import Observation

/// The stats looked at: a kind over a period. What was answered stays while
/// it is asked for again.
@MainActor
@Observable
final class StatsModel {

    struct Page: Hashable {
        let kind: WatchedKind
        let period: StatsPeriod
    }

    struct Answer {
        let stats: WatchStats
        /// "That's 22 hours more than by this day in 2025."
        let comparison: String?
        let columns: StatsColumns
    }

    enum Trouble {
        case failed(MeleteError)
        /// The server is older than the stats.
        case tooOld
    }

    private(set) var answers: [Page: Answer] = [:]
    private(set) var trouble: Trouble?

    /// How many of each top list.
    private static let most = 10

    func load(_ page: Page, with client: MeleteClient) async {
        trouble = nil
        let now = Date.now
        do {
            async let earlier = Self.minutesBefore(page, now: now, client)
            let stats = try await client.watchStats(of: page.kind, in: page.period.span(now: now), limit: Self.most, now: now)
            let before = await earlier
            answers[page] = Answer(
                stats: stats,
                comparison: before.flatMap { Format.compared(minutes: stats.minutes, with: $0, page.period.before(now: now)) },
                columns: StatsColumns(page.period, of: stats, now: now)
            )
        } catch {
            // Left for another kind or period: that one's answer is what counts.
            guard !Task.isCancelled, answers[page] == nil else { return }
            if case .notFound = error {
                trouble = .tooOld
            } else {
                trouble = .failed(error)
            }
        }
    }

    /// The time in as much of the period before. A page without the
    /// comparison is still worth showing, so its failure says nothing.
    private static func minutesBefore(_ page: Page, now: Date, _ client: MeleteClient) async -> Int? {
        guard let span = page.period.spanBefore(now: now) else { return nil }
        return try? await client.watchStats(of: page.kind, in: span, limit: 1, now: now).minutes
    }
}

// MARK: - Words

extension WatchedKind {

    var name: String {
        rawValue.capitalized
    }
}

extension StatsPeriod {

    var name: String {
        switch self {
        case .month: "This Month"
        case .year: "This Year"
        case .last: "Last Year"
        case .all: "All Time"
        }
    }

    /// "Nothing watched this year."
    var when: String {
        self == .all ? "yet" : name.lowercased()
    }

    /// What it is held against: "by this day in November", "in 2024".
    func before(now: Date = .now) -> String {
        guard let from = spanBefore(now: now)?.from else { return "before" }
        return switch self {
        case .month: "by this day in \(from.formatted(.dateTime.month(.wide)))"
        case .last: "in \(from.formatted(.dateTime.year()))"
        case .year, .all: "by this day in \(from.formatted(.dateTime.year()))"
        }
    }
}

/// One figure with its name, and what it is of.
struct StatsFact: Identifiable {
    let name: String
    let value: String
    var detail: String?

    var id: String {
        name
    }

    static func facts(of stats: WatchStats, _ kind: WatchedKind) -> [StatsFact] {
        let isMovies = kind == .movies
        let one = isMovies ? "movie" : "episode"
        var facts = [StatsFact(name: isMovies ? "Movies Finished" : "Episodes Finished", value: stats.finished.formatted())]
        if !isMovies {
            facts.append(StatsFact(name: "Titles", value: stats.titles.formatted()))
        }
        if stats.started > 0 {
            let share = min(1, Double(stats.finished) / Double(stats.started))
            facts.append(StatsFact(
                name: "Finished",
                value: share.formatted(.percent.precision(.fractionLength(0))),
                detail: "of the \(Format.count(stats.started, one)) you started"
            ))
        }
        if stats.again > 0 {
            facts.append(StatsFact(name: "Watched Again", value: Format.count(stats.again, one)))
        }
        if let run = stats.longestRun {
            facts.append(StatsFact(
                name: "Longest Run",
                value: "\(run.episodes.formatted()) in a day",
                detail: "\(run.title.title), \(date(run.date))"
            ))
        }
        if let day = stats.busiestDay {
            facts.append(StatsFact(name: "Longest Day", value: Format.shortTime(minutes: day.minutes), detail: date(day.date)))
        }
        return facts
    }

    private static func date(_ text: String) -> String {
        ViewingClock.day(text).map(Format.fullDate) ?? text
    }
}

/// Time shared out over names, most first.
struct StatsBreakdown: Identifiable {
    let name: String
    let bars: [TimeBar]

    var id: String {
        name
    }

    /// How many of each.
    private static let most = 5

    /// What there is to tell of: nothing without any, and for what always
    /// has one, only when there is more than one to tell apart.
    static func breakdowns(of stats: WatchStats) -> [StatsBreakdown] {
        let lists: [(String, [(String, Int)], least: Int)] = [
            ("Genres", shares(stats.genres), 1),
            ("Studios and Networks", shares(stats.studios), 1),
            ("Directors", shares(stats.directors), 1),
            ("Who You Saw Most", shares(stats.cast), 1),
            ("When It Came Out", stats.decades.map { ("\(String($0.decade))s", $0.minutes) }.sorted { $0.1 > $1.1 }, 2),
            ("Audio Language", languages(stats.audio), 2),
        ]
        return lists.filter { $0.1.count >= $0.least }.map { name, items, _ in
            StatsBreakdown(name: name, bars: items.prefix(most).map { TimeBar(name: $0.0, minutes: $0.1) })
        }
    }

    private static func shares(_ shares: [WatchStats.Share]) -> [(String, Int)] {
        shares.map { ($0.name, $0.minutes) }
    }

    /// One language by several codes ("ja", "jpn") is one bar.
    private static func languages(_ audio: [WatchStats.Share]) -> [(String, Int)] {
        let named = audio.map { (LanguagesView.name($0.name), $0.minutes) }
        return Dictionary(named) { $0 + $1 }.map { ($0.key, $0.value) }.sorted { $0.1 > $1.1 }
    }
}
