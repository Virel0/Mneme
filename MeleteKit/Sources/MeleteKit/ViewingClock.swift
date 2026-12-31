//
// Mneme is free software: you can redistribute it and/or modify it under the
// terms of the GNU General Public License as published by the Free Software
// Foundation, either version 3 of the License, or (at your option) any later
// version. See LICENSE.md.
//
// Copyright (c) 2026 Mneme contributors
//

import Foundation

/// The device's clock over a stretch of time, as Melete's figures ask for
/// it: the offset from UTC when it begins, and where that changes.
public struct ViewingClock: Equatable, Sendable {

    public struct Change: Equatable, Sendable {
        /// Unix seconds.
        public let at: Int
        public let offsetMinutes: Int
    }

    public let offsetMinutes: Int
    public let changes: [Change]

    /// The most changes Melete takes.
    private static let most = 200

    public init(from: Date, to: Date, zone: TimeZone = .current) {
        offsetMinutes = zone.secondsFromGMT(for: from) / 60
        var changes: [Change] = []
        var offset = offsetMinutes
        var at = from
        while let next = zone.nextDaylightSavingTimeTransition(after: at), next > at, next < to {
            let after = zone.secondsFromGMT(for: next) / 60
            if after != offset {
                changes.append(Change(at: Int(next.timeIntervalSince1970), offsetMinutes: after))
                offset = after
            }
            at = next
        }
        self.changes = changes.suffix(Self.most)
    }

    /// The clock for a year's replay, from the start of the year before.
    public init(replayOf year: Int, zone: TimeZone = .current) {
        self.init(
            from: Self.newYear(year - 1, zone: zone),
            to: Self.newYear(year + 1, zone: zone),
            zone: zone
        )
    }

    var query: [URLQueryItem] {
        var items = [URLQueryItem(name: "offset_minutes", value: String(offsetMinutes))]
        if !changes.isEmpty {
            let list = changes.map { "\($0.at):\($0.offsetMinutes)" }.joined(separator: ",")
            items.append(URLQueryItem(name: "offset_changes", value: list))
        }
        return items
    }

    /// Melete's years are the common calendar's, whatever the device uses.
    static func calendar(_ zone: TimeZone) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        return calendar
    }

    static func newYear(_ year: Int, zone: TimeZone) -> Date {
        // The first of January exists in every year and zone.
        calendar(zone).date(from: DateComponents(year: year, month: 1, day: 1)) ?? .distantPast
    }

    /// "2028-02-13" as the start of that day here.
    public static func day(_ text: String, zone: TimeZone = .current) -> Date? {
        let parts = text.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { return nil }
        return calendar(zone).date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2]))
    }
}

/// When the yearly replay is open: from 1 December of its year, for good.
public enum ReplaySeason {

    private static func parts(_ now: Date, _ zone: TimeZone) -> (year: Int, month: Int) {
        let parts = ViewingClock.calendar(zone).dateComponents([.year, .month], from: now)
        return (parts.year ?? 0, parts.month ?? 1)
    }

    /// The last year whose replay is open.
    public static func latest(now: Date = .now, zone: TimeZone = .current) -> Int {
        let (year, month) = parts(now, zone)
        return month == 12 ? year : year - 1
    }

    /// The year whose replay is news: December's, and in January the one
    /// just ended; nil the rest of the year.
    public static func news(now: Date = .now, zone: TimeZone = .current) -> Int? {
        [1, 12].contains(parts(now, zone).month) ? latest(now: now, zone: zone) : nil
    }
}
