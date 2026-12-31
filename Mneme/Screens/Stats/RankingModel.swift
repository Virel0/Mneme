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

/// A ranking of what was finished of a kind, and the asking that finds a
/// title's place in it: how it was, then which of two was liked more.
@MainActor
@Observable
final class RankingModel {

    enum State {
        case loading
        case failed(MeleteError)
        /// The server is older than the ranking.
        case tooOld
        case ready
    }

    /// Where the asking about a title has got to.
    struct Asking: Equatable {

        enum Step: Equatable {
            case feeling
            case question(RankingQuestion)
            case placed(Ranking)
        }

        let title: BriefTitle
        var feeling: RankingFeeling?
        var answers: [RankingAnswer] = []
        var step: Step = .feeling
    }

    private(set) var state: State = .loading
    /// Best first.
    private(set) var ranked: [Ranking] = []
    /// Finished and not ranked yet, last finished first.
    private(set) var waiting: [BriefTitle] = []
    /// All that are waiting, listed or not.
    private(set) var waitingTotal = 0
    private(set) var asking: Asking?
    /// What went wrong with the last press, until the next.
    private(set) var note: String?

    /// Put off for now, while the page is open.
    @ObservationIgnored
    private var later: Set<BriefTitle> = []
    @ObservationIgnored
    private var isSending = false

    /// How many of what's waiting to list.
    private static let listed = 100

    let kind: WatchedKind

    init(kind: WatchedKind) {
        self.kind = kind
    }

    /// What to ask about after this one.
    var next: BriefTitle? {
        waiting.first { !later.contains($0) && $0 != asking?.title }
    }

    /// Whether the title asked about has a place already.
    var isRanked: Bool {
        ranked.contains { $0.title == asking?.title }
    }

    func load(with client: MeleteClient) async {
        do {
            try await refresh(client)
            state = .ready
            if asking == nil {
                asking = next.map { Asking(title: $0) }
            }
        } catch {
            guard !Task.isCancelled else { return }
            if case .notFound = error {
                state = .tooOld
            } else {
                state = .failed(error)
            }
        }
    }

    private func refresh(_ client: MeleteClient) async throws(MeleteError) {
        let ranked = try await client.ranking(of: kind)
        let unranked = try await client.unranked(of: kind, limit: Self.listed)
        self.ranked = ranked
        waiting = unranked.items.map(\.title)
        waitingTotal = unranked.total
    }

    /// Begins on a title: one never ranked, or one to move.
    func ask(_ title: BriefTitle?) {
        note = nil
        asking = title.map { Asking(title: $0) }
    }

    func putOff() {
        if let title = asking?.title {
            later.insert(title)
        }
        ask(next)
    }

    func feel(_ feeling: RankingFeeling, with client: MeleteClient) async {
        await send(feeling, [], client)
    }

    func prefer(_ preference: RankingAnswer.Preference, with client: MeleteClient) async {
        guard let asking, let feeling = asking.feeling, case let .question(question) = asking.step else { return }
        await send(feeling, asking.answers + [RankingAnswer(than: question.than, prefer: preference)], client)
    }

    /// One answer fewer, or back to how it was.
    func undo(with client: MeleteClient) async {
        guard let asking, !isSending else { return }
        if let feeling = asking.feeling, !asking.answers.isEmpty {
            await send(feeling, asking.answers.dropLast(), client)
        } else {
            ask(asking.title)
        }
    }

    func takeOut(with client: MeleteClient) async {
        guard let title = asking?.title, !isSending else { return }
        isSending = true
        defer { isSending = false }
        do throws(MeleteError) {
            try await client.unrank(title)
            later.insert(title)
            try await refresh(client)
            ask(next)
        } catch {
            note = "Couldn't take it out. \(error.localizedDescription)"
        }
    }

    /// Every answer so far goes each time; what is on screen stays if it
    /// fails.
    private func send(_ feeling: RankingFeeling, _ answers: [RankingAnswer], _ client: MeleteClient) async {
        guard let title = asking?.title, !isSending else { return }
        isSending = true
        defer { isSending = false }
        note = nil
        do throws(MeleteError) {
            let step = try await client.rank(title, feeling: feeling, answers: answers)
            if let ranked = step.ranked {
                // Its place is found, even if the list doesn't load again.
                try? await refresh(client)
                asking = Asking(title: title, feeling: feeling, answers: answers, step: .placed(ranked))
            } else if let question = step.question {
                asking = Asking(title: title, feeling: feeling, answers: answers, step: .question(question))
            }
        } catch .server(status: 409, _) {
            ask(title)
            note = "Your ranking changed meanwhile, so this one starts again."
        } catch {
            note = "Couldn't rank it. \(error.localizedDescription)"
        }
    }
}
