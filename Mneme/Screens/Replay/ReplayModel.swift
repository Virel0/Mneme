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

/// A yearly Replay being looked at: its story, the card it is on, and what
/// was guessed.
@MainActor
@Observable
final class ReplayModel {

    enum State {
        case loading
        case failed(MeleteError)
        /// Nothing to tell of the year, if it got that far, and why.
        case empty(Int?, String)
        case story(YearReplay)
    }

    private(set) var state: State = .loading
    private(set) var cards: [ReplayCard] = []
    private(set) var at = 0
    /// Going from card to card by itself, once asked to.
    var isPlaying = false
    private(set) var guessed: BriefTitle?

    /// The years to look back at, latest first. Some may hold too little for
    /// a story.
    private(set) var years: [Int] = []
    /// The year last asked for, to ask again after a failure; nil for the
    /// latest.
    private(set) var asked: Int?

    var card: ReplayCard? {
        cards.indices.contains(at) ? cards[at] : nil
    }

    var isLast: Bool {
        at == cards.count - 1
    }

    /// The year asked for, else the last one open; when that holds nothing,
    /// the last that does.
    func load(_ year: Int?, with client: MeleteClient) async {
        state = .loading
        isPlaying = false
        asked = year
        let latest = ReplaySeason.latest()
        let first = year ?? latest
        do {
            var story = try await Self.story(first, client)
            var cards = ReplayCard.cards(of: story)
            years = story.years.filter { $0 <= latest }.reversed()
            if year == nil {
                // A year is listed with anything in it, a story or not.
                for other in years where cards.isEmpty && other != first {
                    story = try await Self.story(other, client)
                    cards = ReplayCard.cards(of: story)
                }
            }
            guard !cards.isEmpty else {
                state = .empty(first, "There isn't enough in \(first) for a Replay yet: it takes an hour of anything you watch here.")
                return
            }
            self.cards = cards
            at = 0
            guessed = nil
            state = .story(story)
        } catch .notFound {
            state = .empty(nil, "Replay needs Melete 0.17 or later on your server.")
        } catch {
            state = .failed(error)
        }
    }

    private static func story(_ year: Int, _ client: MeleteClient) async throws(MeleteError) -> YearReplay {
        try await client.replay(year: year, clock: ViewingClock(replayOf: year))
    }

    /// On by one; past the last card, back to the first.
    func next() {
        if isLast {
            at = 0
            guessed = nil
            isPlaying = false
        } else {
            at += 1
        }
    }

    func back() {
        at = max(0, at - 1)
    }

    func guess(_ title: BriefTitle) {
        guessed = title
    }

    /// How long a card stays while playing by itself; a question gets longer.
    var cardTime: Duration {
        if case .guess = card {
            .seconds(14)
        } else {
            .seconds(7)
        }
    }
}

/// One card of the story, with what it shows. Which there are and their
/// order come from the server; one this app doesn't know is left out.
enum ReplayCard {
    case opening
    case total(YearReplay.Total)
    case guess([BriefTitle], answer: BriefTitle)
    case top(ReplayTitle)
    case topFive([ReplayTitle])
    case months(YearReplay.Months)
    case hours(YearReplay.Hours)
    case surprise(YearReplay.Surprise)
    case lastYear([YearReplay.Change])
    case ranked([BriefTitle])
    case summary(YearReplay.Summary)

    static func cards(of story: YearReplay) -> [ReplayCard] {
        let cards = story.cards.compactMap { ReplayCard(key: $0, of: story) }
        return cards.isEmpty ? [] : [.opening] + cards
    }

    private init?(key: String, of story: YearReplay) {
        let card: ReplayCard? = switch key {
        case "total": story.total.map(ReplayCard.total)
        case "guess": story.guess.flatMap { guess in story.top.map { .guess(guess.titles, answer: $0.title) } }
        case "top": story.top.map(ReplayCard.top)
        case "top_five": story.topFive.map(ReplayCard.topFive)
        case "months": story.months.map(ReplayCard.months)
        case "hours": story.hours.map(ReplayCard.hours)
        case "surprise": story.surprise.map(ReplayCard.surprise)
        case "last_year": story.lastYear.map { .lastYear($0.parts) }
        case "ranked": story.ranked.map { .ranked($0.titles) }
        case "summary": story.summary.map(ReplayCard.summary)
        default: nil
        }
        guard let card else { return nil }
        self = card
    }

    /// The poster behind the card, taking turns through the year's
    /// favourites so it isn't always the same one.
    func picture(in story: YearReplay) -> String? {
        let five = story.topFive ?? []
        func favourite(_ index: Int) -> BriefTitle? {
            five.indices.contains(index) ? five[index].title : story.top?.title
        }
        let title: BriefTitle? = switch self {
        // Its own answer behind it would give the guess away.
        case .guess: nil
        case .opening, .top, .lastYear, .summary: story.top?.title
        case .total, .topFive: favourite(1)
        case .months: favourite(2)
        case .hours: favourite(3)
        case let .surprise(surprise): surprise.title ?? story.top?.title
        case let .ranked(titles): titles.first
        }
        return title?.poster
    }
}
