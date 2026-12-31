//
// Mneme is free software: you can redistribute it and/or modify it under the
// terms of the GNU General Public License as published by the Free Software
// Foundation, either version 3 of the License, or (at your option) any later
// version. See LICENSE.md.
//
// Copyright (c) 2026 Mneme contributors
//

import Foundation

/// A stretch of time the stats are for, as Melete's own stats page has them.
public enum StatsPeriod: String, CaseIterable, Hashable, Sendable {
    case month
    case year
    case last
    case all

    /// What a period covers, and as much of the one before to hold it
    /// against, so half a year isn't held against a whole one.
    public struct Span: Equatable, Sendable {
        /// Nil from the first thing watched.
        public let from: Date?
        /// Nil up to now.
        public let to: Date?

        public init(from: Date?, to: Date?) {
            self.from = from
            self.to = to
        }

        /// How far back clock changes are listed for all time.
        private static let longest: TimeInterval = 20 * 366 * 86400

        func clock(now: Date) -> ViewingClock {
            ViewingClock(from: from ?? now.addingTimeInterval(-Self.longest), to: to ?? now)
        }
    }

    public func span(now: Date = .now, zone: TimeZone = .current) -> Span {
        let year = Self.year(now, zone)
        return switch self {
        case .month: Span(from: Self.monthStart(now, zone), to: nil)
        case .year: Span(from: ViewingClock.newYear(year, zone: zone), to: nil)
        case .last: Span(from: ViewingClock.newYear(year - 1, zone: zone), to: ViewingClock.newYear(year, zone: zone))
        case .all: Span(from: nil, to: nil)
        }
    }

    /// As much of the month or year before; nil for all time.
    public func spanBefore(now: Date = .now, zone: TimeZone = .current) -> Span? {
        let calendar = ViewingClock.calendar(zone)
        let year = Self.year(now, zone)
        switch self {
        case .all:
            return nil
        case .last:
            return Span(from: ViewingClock.newYear(year - 2, zone: zone), to: ViewingClock.newYear(year - 1, zone: zone))
        case .month, .year:
            let start = self == .month ? Self.monthStart(now, zone) : ViewingClock.newYear(year, zone: zone)
            let gone = calendar.dateComponents([.month, .day, .hour, .minute, .second], from: start, to: now)
            guard let earlier = calendar.date(byAdding: self == .month ? .month : .year, value: -1, to: start),
                  let then = calendar.date(byAdding: gone, to: earlier)
            else { return nil }
            // The month before may be shorter: its end is as far as it goes.
            return Span(from: earlier, to: min(then, start))
        }
    }

    private static func year(_ now: Date, _ zone: TimeZone) -> Int {
        ViewingClock.calendar(zone).component(.year, from: now)
    }

    private static func monthStart(_ now: Date, _ zone: TimeZone) -> Date {
        let calendar = ViewingClock.calendar(zone)
        return calendar.date(from: calendar.dateComponents([.year, .month], from: now)) ?? now
    }
}

/// The columns a period's time is drawn as: a month's days, a year's months,
/// and for all time its months, or its years once there are more than twelve
/// months.
public struct StatsColumns: Equatable, Sendable {

    public enum Unit: Sendable {
        case day
        case month
        case year
    }

    public struct Column: Equatable, Identifiable, Sendable {
        /// The start of the day, month or year.
        public let start: Date
        public let minutes: Int

        public var id: Date {
            start
        }
    }

    public let unit: Unit
    public let columns: [Column]

    private static let mostMonths = 12

    public init(_ period: StatsPeriod, of stats: WatchStats, now: Date = .now, zone: TimeZone = .current) {
        let calendar = ViewingClock.calendar(zone)
        let today = calendar.dateComponents([.year, .month], from: now)
        let (year, month) = (today.year ?? 0, today.month ?? 1)
        switch period {
        case .month:
            let start = calendar.date(from: today) ?? now
            let days = calendar.range(of: .day, in: .month, for: start) ?? 1 ..< 2
            let minutes = Dictionary(stats.days.map { ($0.date, $0.minutes) }) { $0 + $1 }
            self.init(unit: .day, columns: days.compactMap { day in
                let key = String(format: "%04d-%02d-%02d", year, month, day)
                return ViewingClock.day(key, zone: zone).map { Column(start: $0, minutes: minutes[key] ?? 0) }
            })
        case .year:
            self.init(monthsFrom: (year, 1), count: Self.mostMonths, of: stats, zone: zone)
        case .last:
            self.init(monthsFrom: (year - 1, 1), count: Self.mostMonths, of: stats, zone: zone)
        case .all:
            let first = stats.months.first?.month.split(separator: "-").compactMap { Int($0) } ?? []
            guard first.count == 2 else {
                self.init(unit: .month, columns: [])
                return
            }
            let spanned = max(1, (year - first[0]) * 12 + month - first[1] + 1)
            if spanned <= Self.mostMonths {
                self.init(monthsFrom: (first[0], first[1]), count: spanned, of: stats, zone: zone)
            } else {
                self.init(unit: .year, columns: (first[0] ... max(first[0], year)).map { year in
                    let ofYear = stats.months.filter { $0.month.hasPrefix(String(format: "%04d-", year)) }
                    return Column(start: ViewingClock.newYear(year, zone: zone), minutes: ofYear.reduce(0) { $0 + $1.minutes })
                })
            }
        }
    }

    private init(unit: Unit, columns: [Column]) {
        self.unit = unit
        self.columns = columns
    }

    private init(monthsFrom first: (year: Int, month: Int), count: Int, of stats: WatchStats, zone: TimeZone) {
        let minutes = Dictionary(stats.months.map { ($0.month, $0.minutes) }) { $0 + $1 }
        self.init(unit: .month, columns: (0 ..< count).compactMap { index in
            let months = first.year * 12 + first.month - 1 + index
            let key = String(format: "%04d-%02d", months / 12, months % 12 + 1)
            return ViewingClock.day("\(key)-01", zone: zone).map { Column(start: $0, minutes: minutes[key] ?? 0) }
        })
    }
}
