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

/// What the viewer watched, in figures: movies, shows and anime each over a
/// month, a year or all time. Only theirs, from their own history.
struct StatsView: View {

    @Environment(Library.self)
    private var library
    @Environment(Router.self)
    private var router

    /// The kind looked at last.
    @AppStorage("statsKind")
    private var kind: WatchedKind = .movies
    @State
    private var period: StatsPeriod = .year
    @State
    private var model = StatsModel()

    private var page: StatsModel.Page {
        .init(kind: kind, period: period)
    }

    var body: some View {
        Group {
            if case .tooOld = model.trouble {
                ArtPage(art: "ArtNoMatches", title: "Your Stats", message: "Stats need Melete 0.17 or later on your server.")
            } else {
                ScrollView(.vertical) {
                    VStack(alignment: .leading, spacing: StatsLayout.spacing) {
                        head
                        content
                    }
                    .padding(.vertical, StatsLayout.vertical)
                }
            }
        }
        .task(id: page) {
            await model.load(page, with: library.client)
        }
        #if os(tvOS)
        .background(PageBackground())
        #else
        .background(Color.mnemePageBackground.ignoresSafeArea())
        .navigationTitle("Your Stats")
        .navigationBarTitleDisplayMode(.inline)
        .refreshable {
            await model.load(page, with: library.client)
        }
        #endif
    }

    private var head: some View {
        VStack(alignment: .leading, spacing: StatsLayout.gap) {
            #if os(tvOS)
            Text("Your Stats")
                .font(.system(size: 56, weight: .heavy))
            HStack(spacing: 60) {
                kinds
                periods
            }
            .focusSection()
            #else
            kinds
            periods
            #endif
        }
        .padding(.horizontal, StatsLayout.edge)
    }

    private var kinds: some View {
        Picker("Kind", selection: $kind) {
            ForEach(WatchedKind.allCases, id: \.self) { Text($0.name).tag($0) }
        }
        .pickerStyle(.segmented)
    }

    private var periods: some View {
        Picker("Period", selection: $period) {
            ForEach(StatsPeriod.allCases, id: \.self) { Text($0.name).tag($0) }
        }
        .pickerStyle(.segmented)
    }

    @ViewBuilder
    private var content: some View {
        if let answer = model.answers[page] {
            figures(answer)
        } else if case let .failed(error) = model.trouble {
            VStack(alignment: .leading, spacing: StatsLayout.gap) {
                Text("Couldn't load your stats. \(error.localizedDescription)")
                    .foregroundStyle(.secondary)
                ActionButton(title: "Try Again", systemImage: "arrow.clockwise", isProminent: false) {
                    Task { await model.load(page, with: library.client) }
                }
            }
            .padding(.horizontal, StatsLayout.edge)
        } else {
            LoadingMark()
                .frame(maxWidth: .infinity, minHeight: 300)
        }
    }

    @ViewBuilder
    private func figures(_ answer: StatsModel.Answer) -> some View {
        let stats = answer.stats
        let isEmpty = stats.minutes == 0 && stats.started == 0
        lead(answer, isEmpty: isEmpty)
        if !isEmpty {
            VStack(alignment: .leading, spacing: StatsLayout.gap) {
                StatsFacts(facts: StatsFact.facts(of: stats, kind))
                if stats.minutes > 0 {
                    StatsChart(drawn: answer.columns)
                }
            }
            .padding(.horizontal, StatsLayout.edge)

            if !stats.topTitles.isEmpty {
                PosterShelf(title: "Most Time With", items: stats.topTitles.map(poster))
            }

            LazyVGrid(columns: StatsLayout.columns, alignment: .leading, spacing: StatsLayout.gap) {
                ForEach(StatsBreakdown.breakdowns(of: stats)) { breakdown in
                    ReadingPanel {
                        VStack(alignment: .leading, spacing: StatsLayout.gap) {
                            StatsHeading(text: breakdown.name)
                            TimeBars(bars: breakdown.bars, font: .callout)
                        }
                    }
                }
            }
            .focusSection()
            .padding(.horizontal, StatsLayout.edge)
        }
    }

    /// The time in words, how it compares, and the ways on.
    private func lead(_ answer: StatsModel.Answer, isEmpty: Bool) -> some View {
        VStack(alignment: .leading, spacing: StatsLayout.gap) {
            VStack(alignment: .leading, spacing: 8) {
                Text(isEmpty
                    ? "Nothing watched \(period.when)"
                    : "\(Format.longTime(minutes: answer.stats.minutes)) watching \(kind.rawValue)")
                    .font(ReplayMetrics.heading)
                    .accessibilityAddTraits(.isHeader)
                Text(isEmpty ? "Your stats fill in by themselves as you watch." : said(answer))
                    .font(ReplayMetrics.words)
                    .foregroundStyle(.secondary)
            }
            .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: StatsLayout.gap / 2) {
                ActionButton(title: "Rank Your \(kind.name)", systemImage: "list.number", isProminent: false) {
                    router.ranking(kind)
                }
                ActionButton(title: "Your Replay", systemImage: "sparkles", isProminent: false) {
                    router.replay(nil)
                }
            }
            .focusSection()
        }
        .padding(.horizontal, StatsLayout.edge)
    }

    private func said(_ answer: StatsModel.Answer) -> String {
        let favourite = answer.stats.topTitles.first.flatMap { top in
            top.minutes > 0 ? "You spent the most time with \(top.title.title): \(Format.longTime(minutes: top.minutes))." : nil
        }
        return [answer.comparison, favourite].compactMap(\.self).joined(separator: " ")
    }

    private func poster(_ top: WatchStats.TopTitle) -> PosterShelf.Item {
        let title = top.title
        let ref = TitleRef(kind: title.kind, id: title.id)
        return PosterShelf.Item(
            id: "\(title.kind.rawValue)-\(title.id)",
            poster: title.poster,
            title: title.title,
            caption: title.kind == .movie
                ? Format.shortTime(minutes: top.minutes)
                : "\(Format.shortTime(minutes: top.minutes)) · \(Format.count(top.finished, "episode"))"
        ) {
            router.open(TitleSummary(placeholder: ref, title: title.title, poster: title.poster, year: title.year))
        }
    }
}

/// The figures side by side, or two by two on a phone.
private struct StatsFacts: View {

    let facts: [StatsFact]

    var body: some View {
        ReadingPanel {
            #if os(tvOS)
            HStack(alignment: .top, spacing: 40) {
                ForEach(facts) { fact($0) }
            }
            #else
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 140), alignment: .topLeading)], alignment: .leading, spacing: 18) {
                ForEach(facts) { fact($0) }
            }
            #endif
        }
    }

    private func fact(_ fact: StatsFact) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(fact.name)
                .font(ReplayMetrics.note)
                .foregroundStyle(.secondary)
            Text(fact.value)
                .font(.title3.bold())
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            if let detail = fact.detail {
                Text(detail)
                    .font(ReplayMetrics.note)
                    .foregroundStyle(.secondary)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

/// The time by day, month or year.
private struct StatsChart: View {

    let drawn: StatsColumns

    #if os(tvOS)
    private static let height: CGFloat = 260
    #else
    private static let height: CGFloat = 140
    #endif

    var body: some View {
        let most = drawn.columns.map(\.minutes).max() ?? 0
        ReadingPanel {
            VStack(alignment: .leading, spacing: StatsLayout.gap) {
                StatsHeading(text: "Time by \(unit)")
                TimeColumns(
                    columns: drawn.columns.enumerated().map { index, column in
                        TimeColumns.Column(id: index, label: label(column, at: index), name: name(column), minutes: column.minutes)
                    },
                    // The latest of a tie, as the longest day is.
                    fullest: most > 0 ? drawn.columns.lastIndex { $0.minutes == most } : nil,
                    height: Self.height
                )
            }
        }
    }

    private var unit: String {
        switch drawn.unit {
        case .day: "Day"
        case .month: "Month"
        case .year: "Year"
        }
    }

    /// A month has too many days to number each.
    private func label(_ column: StatsColumns.Column, at index: Int) -> String? {
        switch drawn.unit {
        case .day: index % 5 == 0 ? String(index + 1) : nil
        case .month: column.start.formatted(.dateTime.month(.narrow))
        case .year: column.start.formatted(.dateTime.year())
        }
    }

    private func name(_ column: StatsColumns.Column) -> String {
        switch drawn.unit {
        case .day: Format.dayAndMonth(column.start)
        case .month: column.start.formatted(.dateTime.month(.wide).year())
        case .year: column.start.formatted(.dateTime.year())
        }
    }
}

struct StatsHeading: View {

    let text: String

    var body: some View {
        Text(text)
            .font(.headline)
            .accessibilityAddTraits(.isHeader)
    }
}

/// The measures the stats and the ranking share.
enum StatsLayout {
    #if os(tvOS)
    static let edge = RowLayout.edge
    static let spacing: CGFloat = 56
    static let gap: CGFloat = 32
    static let vertical: CGFloat = 80
    static let columns = Array(repeating: GridItem(.flexible(), spacing: 32, alignment: .top), count: 3)
    #else
    static let edge = TouchLayout.edge
    static let spacing: CGFloat = 28
    static let gap: CGFloat = 14
    static let vertical: CGFloat = 12
    static let columns = [GridItem(.adaptive(minimum: 320), spacing: 14, alignment: .top)]
    #endif
}
