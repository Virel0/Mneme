//
// Mneme is free software: you can redistribute it and/or modify it under the
// terms of the GNU General Public License as published by the Free Software
// Foundation, either version 3 of the License, or (at your option) any later
// version. See LICENSE.md.
//
// Copyright (c) 2026 Mneme contributors
//

import MeleteKit
import SwiftUI

/// What one card of the Replay says, in the words Melete's own page uses.
struct ReplayCardView: View {

    let card: ReplayCard
    let story: YearReplay
    let guessed: BriefTitle?
    let guess: (BriefTitle) -> Void
    let focus: FocusState<ReplayFocus?>.Binding

    var body: some View {
        switch card {
        case .opening:
            lines {
                ReplayFigure(value: String(story.year))
                heading(story.over ? "Films and stories. Here's your year." : "Films and stories. Here's your year so far.")
            }
        case let .total(total):
            self.total(total)
        case let .guess(titles, answer):
            ReplayGuess(titles: titles, answer: answer, guessed: guessed, guess: guess, focus: focus)
        case let .top(top):
            beside {
                ReplayPoster(title: top.title, width: ReplayPoster.large)
            } and: {
                lines {
                    heading(top.title.title)
                    words("\(Self.took(top)).\(Self.lastTime(top))")
                }
            }
        case let .topFive(five):
            lines {
                heading("Your top \(Self.number(five.count))")
                ReplayTitles(titles: five.map { ($0.title, Format.shortTime(minutes: $0.minutes)) })
            }
        case let .months(months):
            lines {
                heading("\(Self.month(months.fullest, .wide)) was your fullest month")
                words("\(Format.longTime(minutes: months.minutes.max() ?? 0)), more than any other.")
                MonthColumns(months: months)
            }
        case let .hours(hours):
            beside {
                HoursDial(hours: hours)
            } and: {
                lines {
                    heading(Self.timeOfDay(hours.fullest))
                    words("The hour from \(Self.hour(hours.fullest)) was your fullest, all year round.")
                }
            }
        case let .surprise(surprise):
            self.surprise(surprise)
        case let .lastYear(changes):
            lastYear(changes)
        case let .ranked(titles):
            lines {
                heading(titles.count > 1 ? "And the ones you ranked highest" : "And the one you ranked highest")
                ReplayTitles(titles: titles.map { ($0, $0.year.map(String.init) ?? "") })
                words("Your order, not a count of hours.")
            }
        case let .summary(summary):
            self.summary(summary)
        }
    }

    // MARK: - Cards

    private func total(_ total: YearReplay.Total) -> some View {
        let (days, hours) = (total.minutes / 1440, total.minutes / 60 % 24)
        let late = total.parts.compactMap { part in
            part.since.flatMap { ViewingClock.day($0) }.map { "\(Pastime.name(part.pastime)) from \(Format.dayAndMonth($0))" }
        }
        return beside {
            lines {
                words(story.over ? "You spent" : "So far you've spent")
                if days > 0 {
                    ReplayFigure(
                        value: days.formatted(),
                        unit: (days == 1 ? "day" : "days") + (hours > 0 ? " and \(Format.count(hours, "hour"))" : "")
                    )
                } else {
                    ReplayFigure(value: hours.formatted(), unit: hours == 1 ? "hour" : "hours")
                }
                words("On \(Format.count(total.days, "day")) of the year.")
                // What Melete only began to keep during the year holds only
                // part of it.
                if !late.isEmpty {
                    note("\(late.joined(separator: ", ")): that's when the record begins.")
                }
            }
        } and: {
            TimeBars(bars: total.parts.map { TimeBar(name: Pastime.name($0.pastime), minutes: $0.minutes) })
        }
    }

    private func surprise(_ surprise: YearReplay.Surprise) -> some View {
        let day = ViewingClock.day(surprise.date).map(Format.weekdayAndDay) ?? surprise.date
        let time = Format.shortTime(minutes: surprise.amount)
        let (value, unit, said) = switch surprise.what {
        case "episodes_in_a_day": (
                surprise.amount.formatted(),
                "episodes in a day",
                "\(day) belonged to \(surprise.title?.title ?? "one series")"
            )
        case "long_sitting": (time, "in one sitting", "\(day), with \(surprise.title?.title ?? "one title")")
        default: (time, "in one day", "\(day) was your fullest day")
        }
        return lines {
            ReplayFigure(value: value, unit: unit)
            heading(said)
        }
    }

    @ViewBuilder
    private func lastYear(_ changes: [YearReplay.Change]) -> some View {
        // The biggest change comes first, so with none here there's none at all.
        if let first = changes.first {
            let change = first.minutes - first.lastMinutes
            let before = Format.longTime(minutes: first.lastMinutes)
            let against = change == 0 ? "as before" : "\(change > 0 ? "up" : "down") from \(before)"
            lines {
                heading(
                    change == 0
                        ? "Just as much as in \(String(story.year - 1))"
                        : "\(Pastime.change(first.pastime, isMore: change > 0)) than in \(String(story.year - 1))"
                )
                if change != 0 {
                    ReplayFigure(value: "\(change > 0 ? "+" : "−")\(Format.shortTime(minutes: abs(change)))")
                }
                words("\(Format.longTime(minutes: first.minutes)), \(against)\(story.over ? "" : " by this day").")
                if changes.count > 1 {
                    note(changes.dropFirst().map {
                        "\(Pastime.name($0.pastime)): \(Format.shortTime(minutes: $0.minutes)), from \(Format.shortTime(minutes: $0.lastMinutes))"
                    }.joined(separator: ". ") + ".")
                }
            }
        }
    }

    private func summary(_ summary: YearReplay.Summary) -> some View {
        let rows = [
            ("Everything", Format.longTime(minutes: summary.minutes)),
            ("Days with something on", summary.days.formatted()),
        ] + summary.parts.map { part in
            (Pastime.name(part.pastime), part.top?.title.title ?? Format.shortTime(minutes: part.minutes))
        }
        return lines {
            heading(story.over ? "Your \(String(story.year))" : "Your \(String(story.year)), so far")
            Grid(
                alignment: .leadingFirstTextBaseline,
                horizontalSpacing: ReplayMetrics.spacing,
                verticalSpacing: ReplayMetrics.spacing / 2
            ) {
                ForEach(rows, id: \.0) { name, value in
                    GridRow {
                        Text(name).foregroundStyle(.secondary)
                        Text(value).fontWeight(.semibold)
                    }
                }
            }
            .font(ReplayMetrics.words)
        }
    }

    // MARK: - Layout

    /// Lines read down, from the card's left.
    private func lines(@ViewBuilder _ content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: ReplayMetrics.spacing / 2, content: content)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// Two halves: side by side where there's the width, else one over the
    /// other.
    private func beside(@ViewBuilder _ first: () -> some View, @ViewBuilder and second: () -> some View) -> some View {
        #if os(tvOS)
        HStack(spacing: 90) {
            first()
            second()
        }
        #else
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 48) {
                first()
                second()
            }
            .frame(minWidth: 640)
            VStack(alignment: .leading, spacing: 28) {
                first()
                second()
            }
        }
        #endif
    }

    private func heading(_ text: String) -> some View {
        Text(text)
            .font(ReplayMetrics.heading)
            .minimumScaleFactor(0.6)
            .accessibilityAddTraits(.isHeader)
    }

    private func words(_ text: String) -> some View {
        Text(text)
            .font(ReplayMetrics.words)
    }

    private func note(_ text: String) -> some View {
        Text(text)
            .font(ReplayMetrics.note)
            .foregroundStyle(.secondary)
    }

    // MARK: - Words

    /// "148 episodes and 2 days, 11 hours".
    static func took(_ top: ReplayTitle) -> String {
        let time = Format.longTime(minutes: top.minutes)
        guard top.title.kind == "series", top.finished > 0 else { return time }
        return "\(Format.count(top.finished, "episode")) and \(time)"
    }

    private static func lastTime(_ top: ReplayTitle) -> String {
        ViewingClock.day(top.lastOn).map { " The last time was \(Format.dayAndMonth($0))." } ?? ""
    }

    private static func number(_ count: Int) -> String {
        [3: "three", 4: "four", 5: "five"][count] ?? String(count)
    }

    static func month(_ month: Int, _ style: Date.FormatStyle.Symbol.Month) -> String {
        // Any year will do: only the month is written.
        ViewingClock.day("2024-\(month)-1")?.formatted(.dateTime.month(style)) ?? ""
    }

    static func hour(_ hour: Int) -> String {
        Calendar.current.date(bySettingHour: hour, minute: 0, second: 0, of: .now)?.formatted(.dateTime.hour().minute()) ?? "\(hour):00"
    }

    private static func timeOfDay(_ hour: Int) -> String {
        switch hour {
        case ..<5: "You're a night owl"
        case ..<11: "Mornings are yours"
        case ..<17: "Afternoons are yours"
        case ..<21: "Evenings are yours"
        default: "You come alive late"
        }
    }
}

/// The kinds of watching Melete counts apart.
enum Pastime {

    static func name(_ key: String) -> String {
        key.capitalized
    }

    /// "You watched more anime", "You watched fewer movies".
    static func change(_ key: String, isMore: Bool) -> String {
        "You watched \(isMore ? "more" : key == "anime" ? "less" : "fewer") \(key)"
    }
}

/// The card's one large figure, with its unit.
struct ReplayFigure: View {

    let value: String
    var unit: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(value)
                .font(ReplayMetrics.big)
            if let unit {
                Text(unit)
                    .font(ReplayMetrics.unit)
            }
        }
        .lineLimit(1)
        .minimumScaleFactor(0.5)
        .accessibilityElement(children: .combine)
    }
}

/// Which of three took the most time? Each poster is an answer; the right
/// one is ringed once one is chosen.
private struct ReplayGuess: View {

    let titles: [BriefTitle]
    let answer: BriefTitle
    let guessed: BriefTitle?
    let guess: (BriefTitle) -> Void
    let focus: FocusState<ReplayFocus?>.Binding

    var body: some View {
        VStack(alignment: .leading, spacing: ReplayMetrics.spacing) {
            Text("Which one took most of your time?")
                .font(ReplayMetrics.heading)
                .minimumScaleFactor(0.6)
                .accessibilityAddTraits(.isHeader)
            HStack(alignment: .top, spacing: ReplayTitles.spacing) {
                ForEach(Array(titles.enumerated()), id: \.offset) { index, title in
                    Button { guess(title) } label: {
                        VStack(alignment: .leading, spacing: 10) {
                            ReplayPoster(title: title, width: ReplayPoster.medium, isRinged: guessed != nil && title == answer)
                                .opacity(guessed != nil && title != answer ? 0.45 : 1)
                            Text(title.title)
                                .font(ReplayMetrics.note.weight(.semibold))
                                .lineLimit(2, reservesSpace: true)
                                .multilineTextAlignment(.leading)
                                .frame(width: ReplayPoster.medium, alignment: .leading)
                        }
                    }
                    .buttonStyle(PosterCardStyle())
                    .focused(focus, equals: .title(index))
                }
            }
            #if os(tvOS)
            // Room for the poster the remote is on to rise.
            .padding(.top, 20)
            #endif
            .focusSection()
            Text(said)
                .font(ReplayMetrics.words)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var said: String {
        guard let guessed else { return "Pick one." }
        return guessed == answer ? "That's the one." : "It was \(answer.title)."
    }
}

/// Titles in order: posters in a row on the Apple TV, lines on a phone.
private struct ReplayTitles: View {

    let titles: [(title: BriefTitle, detail: String)]

    #if os(tvOS)
    static let spacing: CGFloat = 44
    #else
    static let spacing: CGFloat = 12
    #endif

    var body: some View {
        #if os(tvOS)
        HStack(alignment: .top, spacing: Self.spacing) {
            ForEach(Array(titles.enumerated()), id: \.offset) { _, item in
                VStack(alignment: .leading, spacing: 10) {
                    ReplayPoster(title: item.title, width: ReplayPoster.medium)
                    Text(item.title.title)
                        .font(.callout.weight(.semibold))
                    Text(item.detail)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
                .lineLimit(1)
                .frame(width: ReplayPoster.medium, alignment: .leading)
                .accessibilityElement(children: .combine)
            }
        }
        #else
        VStack(alignment: .leading, spacing: 10) {
            ForEach(Array(titles.enumerated()), id: \.offset) { _, item in
                HStack(spacing: 14) {
                    ReplayPoster(title: item.title, width: 48)
                    Text(item.title.title)
                        .fontWeight(.semibold)
                        .lineLimit(2)
                    Spacer(minLength: 8)
                    Text(item.detail)
                        .foregroundStyle(.secondary)
                }
                .accessibilityElement(children: .combine)
            }
        }
        #endif
    }
}

struct ReplayPoster: View {

    let title: BriefTitle
    let width: CGFloat
    var isRinged = false

    #if os(tvOS)
    static let large: CGFloat = 400
    static let medium: CGFloat = 270
    #else
    static let large: CGFloat = 180
    static let medium: CGFloat = 104
    #endif

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: min(14, width / 9), style: .continuous)
        ArtworkImage(ArtworkSlot(path: title.poster, kind: .poster, width: width)) {
            ZStack {
                Color(white: 0.12)
                Text(title.title)
                    .font(.caption2.bold())
                    .multilineTextAlignment(.center)
                    .padding(6)
            }
        }
        .frame(width: width, height: width * 3 / 2)
        .clipShape(shape)
        .overlay {
            if isRinged {
                shape.strokeBorder(Color.mnemeCyan, lineWidth: 4)
            }
        }
        .accessibilityHidden(true)
    }
}

// MARK: - Figures

/// A name, a bar as long as its share of the longest, and its time.
struct TimeBar: Identifiable {
    let name: String
    let minutes: Int

    var id: String {
        name
    }
}

struct TimeBars: View {

    let bars: [TimeBar]
    var font = ReplayMetrics.words

    #if os(tvOS)
    private static let height: CGFloat = 16
    private static let spacing: CGFloat = 26
    #else
    private static let height: CGFloat = 8
    private static let spacing: CGFloat = 14
    #endif

    var body: some View {
        let most = max(bars.map(\.minutes).max() ?? 1, 1)
        VStack(alignment: .leading, spacing: Self.spacing) {
            ForEach(bars) { bar in
                VStack(alignment: .leading, spacing: Self.spacing / 3) {
                    HStack {
                        Text(bar.name)
                            .lineLimit(1)
                        Spacer(minLength: 12)
                        Text(Format.shortTime(minutes: bar.minutes))
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                    }
                    .font(font)
                    GeometryReader { proxy in
                        Capsule()
                            .fill(Color.mnemeViolet)
                            .frame(width: max(Self.height, proxy.size.width * CGFloat(bar.minutes) / CGFloat(most)))
                    }
                    .frame(height: Self.height)
                    .background(.white.opacity(0.1), in: Capsule())
                }
                .accessibilityElement(children: .combine)
            }
        }
        .frame(maxWidth: .infinity)
    }
}

/// The year's months as columns, the fullest in the wordmark's cyan.
private struct MonthColumns: View {

    let months: YearReplay.Months

    #if os(tvOS)
    private static let height: CGFloat = 320
    private static let spacing: CGFloat = 22
    #else
    private static let height: CGFloat = 180
    private static let spacing: CGFloat = 6
    #endif

    var body: some View {
        let most = max(months.minutes.max() ?? 1, 1)
        HStack(alignment: .bottom, spacing: Self.spacing) {
            ForEach(Array(months.minutes.enumerated()), id: \.offset) { index, minutes in
                let isFullest = index + 1 == months.fullest
                VStack(spacing: 8) {
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(isFullest ? Color.mnemeCyan : Color.mnemeViolet)
                        .frame(height: max(3, Self.height * CGFloat(minutes) / CGFloat(most)))
                    Text(ReplayCardView.month(index + 1, .narrow))
                        .font(ReplayMetrics.note.weight(isFullest ? .bold : .regular))
                        .foregroundStyle(isFullest ? .primary : .secondary)
                }
                .accessibilityElement()
                .accessibilityLabel("\(ReplayCardView.month(index + 1, .wide)), \(Format.shortTime(minutes: minutes))")
            }
        }
    }
}

/// The hours of the day around a dial, midnight at the top, the fullest in
/// the wordmark's cyan.
private struct HoursDial: View {

    let hours: YearReplay.Hours

    #if os(tvOS)
    private static let size: CGFloat = 560
    #else
    private static let size: CGFloat = 260
    #endif

    var body: some View {
        let most = max(hours.minutes.max() ?? 1, 1)
        let (inner, longest) = (Self.size * 0.2, Self.size * 0.28)
        ZStack {
            ForEach(Array(hours.minutes.enumerated()), id: \.offset) { hour, minutes in
                let length = Self.size * 0.02 + longest * CGFloat(minutes) / CGFloat(most)
                Capsule()
                    .fill(hour == hours.fullest ? Color.mnemeCyan : Color.mnemeViolet)
                    .frame(width: Self.size * 0.034, height: length)
                    .offset(y: -(inner + length / 2))
                    .rotationEffect(.degrees(Double(hour) * 15))
            }
            ForEach([0, 6, 12, 18], id: \.self) { hour in
                let turn = Double(hour) * .pi / 12
                Text(String(hour))
                    .font(ReplayMetrics.note)
                    .foregroundStyle(.secondary)
                    .offset(x: sin(turn) * inner * 0.68, y: -cos(turn) * inner * 0.68)
            }
        }
        .frame(width: Self.size, height: Self.size)
        .frame(maxWidth: .infinity)
        .accessibilityElement()
        .accessibilityLabel("Time by the hour of the day, most at \(ReplayCardView.hour(hours.fullest))")
    }
}
