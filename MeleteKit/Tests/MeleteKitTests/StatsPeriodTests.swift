//
// Mneme is free software: you can redistribute it and/or modify it under the
// terms of the GNU General Public License as published by the Free Software
// Foundation, either version 3 of the License, or (at your option) any later
// version. See LICENSE.md.
//
// Copyright (c) 2026 Mneme contributors
//

import Foundation
@testable import MeleteKit
import Testing

struct StatsPeriodTests {

    private static let paris = TimeZone(identifier: "Europe/Paris")!

    private static func date(_ text: String) -> Date {
        try! Date(text, strategy: .iso8601)
    }

    private static func stats(days: [String: Int] = [:], months: [(String, Int)] = []) throws -> WatchStats {
        let json: [String: Any] = [
            "minutes": 0, "titles": 0, "started": 0, "finished": 0, "again": 0,
            "days": days.map { ["date": $0.key, "minutes": $0.value] as [String: Any] },
            "months": months.map { ["month": $0.0, "minutes": $0.1] as [String: Any] },
            "top_titles": [], "genres": [], "studios": [], "directors": [], "cast": [], "decades": [], "audio": [],
        ]
        return try JSONDecoder.melete.decode(WatchStats.self, from: JSONSerialization.data(withJSONObject: json))
    }

    @Test(arguments: [
        (.month, "2026-03-15T12:00:00Z", "2026-02-28T23:00:00Z", nil, "2026-01-31T23:00:00Z", "2026-02-15T12:00:00Z"),
        // February is over before the 31st: all of it.
        (.month, "2026-03-31T12:00:00Z", "2026-02-28T23:00:00Z", nil, "2026-01-31T23:00:00Z", "2026-02-28T23:00:00Z"),
        (.year, "2026-12-31T12:00:00Z", "2025-12-31T23:00:00Z", nil, "2024-12-31T23:00:00Z", "2025-12-31T12:00:00Z"),
        // 29 February has no day of its own the year before.
        (.year, "2028-02-29T12:00:00Z", "2027-12-31T23:00:00Z", nil, "2026-12-31T23:00:00Z", "2027-03-01T12:00:00Z"),
        (.last, "2026-06-01T12:00:00Z", "2024-12-31T23:00:00Z", "2025-12-31T23:00:00Z", "2023-12-31T23:00:00Z", "2024-12-31T23:00:00Z"),
    ] as [(StatsPeriod, String, String, String?, String, String)])
    func `a period is held against as much of the one before`(
        _ period: StatsPeriod,
        _ now: String,
        _ from: String,
        _ to: String?,
        _ fromBefore: String,
        _ toBefore: String
    ) {
        let now = Self.date(now)
        #expect(period.span(now: now, zone: Self.paris) == .init(from: Self.date(from), to: to.map(Self.date)))
        #expect(period.spanBefore(now: now, zone: Self.paris) == .init(from: Self.date(fromBefore), to: Self.date(toBefore)))
    }

    @Test
    func `all time has no start and nothing before it`() {
        #expect(StatsPeriod.all.span() == .init(from: nil, to: nil))
        #expect(StatsPeriod.all.spanBefore() == nil)
    }

    @Test
    func `a month is drawn as its days`() throws {
        let drawn = try StatsColumns(
            .month,
            of: Self.stats(days: ["2026-02-03": 40, "2026-02-28": 90]),
            now: Self.date("2026-02-10T12:00:00Z"),
            zone: Self.paris
        )
        #expect(drawn.unit == .day)
        #expect(drawn.columns.count == 28)
        #expect(drawn.columns[2] == .init(start: Self.date("2026-02-02T23:00:00Z"), minutes: 40))
        #expect(drawn.columns[27].minutes == 90)
    }

    @Test
    func `a year is drawn as its months`() throws {
        let stats = try Self.stats(months: [("2025-03", 10), ("2025-12", 20), ("2026-01", 30)])
        let now = Self.date("2026-02-10T12:00:00Z")
        let last = StatsColumns(.last, of: stats, now: now, zone: Self.paris)
        #expect(last.unit == .month)
        #expect(last.columns.map(\.minutes) == [0, 0, 10, 0, 0, 0, 0, 0, 0, 0, 0, 20])
        #expect(StatsColumns(.year, of: stats, now: now, zone: Self.paris).columns.first?.minutes == 30)
    }

    @Test
    func `all time is drawn as months, then as years past twelve`() throws {
        let stats = try Self.stats(months: [("2025-03", 10), ("2025-12", 20), ("2026-01", 30)])
        let months = StatsColumns(.all, of: stats, now: Self.date("2026-02-10T12:00:00Z"), zone: Self.paris)
        #expect(months.unit == .month)
        #expect(months.columns.map(\.minutes) == [10, 0, 0, 0, 0, 0, 0, 0, 0, 20, 30, 0])
        let years = StatsColumns(.all, of: stats, now: Self.date("2026-03-10T12:00:00Z"), zone: Self.paris)
        #expect(years.unit == .year)
        #expect(years.columns.map(\.minutes) == [30, 30])
        #expect(try StatsColumns(.all, of: Self.stats()).columns.isEmpty)
    }
}
