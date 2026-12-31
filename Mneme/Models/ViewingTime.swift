//
// Mneme is free software: you can redistribute it and/or modify it under the
// terms of the GNU General Public License as published by the Free Software
// Foundation, either version 3 of the License, or (at your option) any later
// version. See LICENSE.md.
//
// Copyright (c) 2026 Mneme contributors
//

import Foundation

/// How the replay and the stats write time, days and counts.
extension Format {

    /// "2 days, 11 hours", "5 hours, 12 minutes", "42 minutes": the two
    /// largest parts.
    static func longTime(minutes: Int) -> String {
        let (days, hours, rest) = (minutes / 1440, minutes / 60 % 24, minutes % 60)
        let parts: [(Int, String)] = days > 0
            ? [(days, "day"), (hours, "hour")]
            : hours > 0 ? [(hours, "hour"), (rest, "minute")] : [(rest, "minute")]
        return parts.enumerated()
            .filter { $0.offset == 0 || $0.element.0 > 0 }
            .map { count($0.element.0, $0.element.1) }
            .joined(separator: ", ")
    }

    /// "59 h", "3 h 10 min", "45 min": whole hours from ten on.
    static func shortTime(minutes: Int) -> String {
        if minutes < 60 {
            return "\(minutes) min"
        }
        if minutes >= 600 {
            return "\(((Double(minutes) / 60).rounded()).formatted(.number.precision(.fractionLength(0)))) h"
        }
        return minutes % 60 == 0 ? "\(minutes / 60) h" : "\(minutes / 60) h \(minutes % 60) min"
    }

    /// "1 episode", "1,204 episodes".
    static func count(_ number: Int, _ one: String) -> String {
        "\(number.formatted()) \(one)\(number == 1 ? "" : "s")"
    }

    /// "13 February".
    static func dayAndMonth(_ date: Date) -> String {
        date.formatted(.dateTime.day().month(.wide))
    }

    /// "13 February 2028".
    static func fullDate(_ date: Date) -> String {
        date.formatted(.dateTime.day().month(.wide).year())
    }

    /// "That's 22 hours more than by this day in 2027.", or nil with nothing
    /// to compare.
    static func compared(minutes: Int, with before: Int, _ words: String) -> String? {
        guard before > 0 else { return nil }
        let apart = abs(minutes - before)
        if apart < 30 {
            return "That's about as much as \(words)."
        }
        let about = apart < 600 ? longTime(minutes: apart) : count(Int((Double(apart) / 60).rounded()), "hour")
        return "That's \(about) \(minutes > before ? "more" : "less") than \(words)."
    }

    /// "Sunday 13 February".
    static func weekdayAndDay(_ date: Date) -> String {
        date.formatted(.dateTime.weekday(.wide).day().month(.wide))
    }
}
