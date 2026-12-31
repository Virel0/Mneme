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

struct ViewingClockTests {

    private static let paris = TimeZone(identifier: "Europe/Paris")!
    private static let tokyo = TimeZone(identifier: "Asia/Tokyo")!

    private static func date(_ text: String) -> Date {
        try! Date(text, strategy: .iso8601)
    }

    @Test
    func `a replay's clock lists both years' changes`() {
        let clock = ViewingClock(replayOf: 2026, zone: Self.paris)
        #expect(clock.offsetMinutes == 60)
        #expect(clock.changes == [
            .init(at: Int(Self.date("2025-03-30T01:00:00Z").timeIntervalSince1970), offsetMinutes: 120),
            .init(at: Int(Self.date("2025-10-26T01:00:00Z").timeIntervalSince1970), offsetMinutes: 60),
            .init(at: Int(Self.date("2026-03-29T01:00:00Z").timeIntervalSince1970), offsetMinutes: 120),
            .init(at: Int(Self.date("2026-10-25T01:00:00Z").timeIntervalSince1970), offsetMinutes: 60),
        ])
    }

    @Test
    func `a clock that never changes sends only its offset`() {
        let clock = ViewingClock(replayOf: 2026, zone: Self.tokyo)
        #expect(clock.query == [URLQueryItem(name: "offset_minutes", value: "540")])
    }

    @Test
    func `changes are sent as time and offset`() {
        let clock = ViewingClock(from: Self.date("2026-03-01T00:00:00Z"), to: Self.date("2026-04-01T00:00:00Z"), zone: Self.paris)
        #expect(clock.query.last == URLQueryItem(name: "offset_changes", value: "1774746000:120"))
    }

    @Test
    func `a day is read on the device's clock`() {
        #expect(ViewingClock.day("2026-02-13", zone: Self.paris) == Self.date("2026-02-12T23:00:00Z"))
        #expect(ViewingClock.day("soon") == nil)
    }

    @Test(arguments: [
        ("2026-11-30T12:00:00Z", 2025, nil),
        ("2026-12-01T12:00:00Z", 2026, 2026),
        ("2027-01-31T12:00:00Z", 2026, 2026),
        ("2027-02-01T12:00:00Z", 2026, nil),
    ] as [(String, Int, Int?)])
    func `a replay opens in December and is news until February`(_ now: String, _ latest: Int, _ news: Int?) {
        #expect(ReplaySeason.latest(now: Self.date(now), zone: Self.paris) == latest)
        #expect(ReplaySeason.news(now: Self.date(now), zone: Self.paris) == news)
    }
}
