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

/// What the viewer finished of a kind, in their own order. One title is
/// asked about at a time, until its place is found; under that the ranking,
/// best first, and what waits for a place. Always optional, and only theirs
/// to see.
struct RankingView: View {

    @Environment(Library.self)
    private var library

    @State
    private var model: RankingModel
    @FocusState
    private var isOnAnswer: Bool

    init(kind: WatchedKind) {
        _model = State(initialValue: RankingModel(kind: kind))
    }

    var body: some View {
        Group {
            switch model.state {
            case .loading:
                LoadingMark()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            case let .failed(error):
                FailureView(title: "Couldn't load your ranking", error: error) {
                    Task { await model.load(with: library.client) }
                }
            case .tooOld:
                ArtPage(art: "ArtNoMatches", title: "Your Ranking", message: "Ranking needs Melete 0.17 or later on your server.")
            case .ready:
                page
            }
        }
        .task {
            await model.load(with: library.client)
        }
        #if os(tvOS)
        .background(PageBackground())
        #else
        .background(Color.mnemePageBackground.ignoresSafeArea())
        .navigationTitle("Your \(model.kind.name), in Order")
        .navigationBarTitleDisplayMode(.inline)
        #endif
    }

    private var page: some View {
        ScrollViewReader { scroll in
            ScrollView(.vertical) {
                VStack(alignment: .leading, spacing: StatsLayout.spacing) {
                    VStack(alignment: .leading, spacing: StatsLayout.gap) {
                        #if os(tvOS)
                        Text("Your \(model.kind.name), in Order")
                            .font(.system(size: 56, weight: .heavy))
                        #endif
                        RankingPanel(model: model, isOnAnswer: $isOnAnswer)
                    }
                    .padding(.horizontal, StatsLayout.edge)
                    .focusSection()

                    lists
                }
                .padding(.vertical, StatsLayout.vertical)
                .id(Self.top)
            }
            // The buttons change with each step, so the remote is put on the
            // new ones; a title chosen further down brings the page up.
            .onChange(of: model.asking) {
                withAnimation { scroll.scrollTo(Self.top, anchor: .top) }
                isOnAnswer = true
            }
        }
    }

    private static let top = "page"

    @ViewBuilder
    private var lists: some View {
        if !model.ranked.isEmpty {
            PosterShelf(title: "Your Ranking", items: model.ranked.map { ranking in
                item(ranking.title, caption: "#\(ranking.place) · \(ranking.scored) · \(ranking.tier)")
            })
        }
        let waiting = model.waiting.filter { $0 != model.asking?.title }
        if !waiting.isEmpty {
            PosterShelf(title: "Not Ranked Yet", items: waiting.map { item($0, caption: $0.year.map(String.init)) })
        }
    }

    private func item(_ title: BriefTitle, caption: String?) -> PosterShelf.Item {
        PosterShelf.Item(id: "\(title.kind)-\(title.id)", poster: title.poster, title: title.title, caption: caption) {
            model.ask(title)
        }
    }
}

extension Ranking {

    /// "9.8".
    var scored: String {
        score.formatted(.number.precision(.fractionLength(1)))
    }
}

/// The asking: how a title was, which of two was liked more, or where it
/// came to stand.
private struct RankingPanel: View {

    @Environment(Library.self)
    private var library

    let model: RankingModel
    let isOnAnswer: FocusState<Bool>.Binding

    var body: some View {
        VStack(alignment: .leading, spacing: StatsLayout.gap) {
            if let asking = model.asking {
                switch asking.step {
                case .feeling:
                    feeling(asking.title)
                case let .question(question):
                    self.question(question, asking.title)
                case let .placed(ranking):
                    placed(ranking)
                }
            } else {
                nothing
            }
            if let note = model.note {
                Text(note)
                    .font(ReplayMetrics.words)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Steps

    @ViewBuilder
    private func feeling(_ title: BriefTitle) -> some View {
        words("How was \(title.title)?", title.year.map(String.init))
        HStack(alignment: .center, spacing: StatsLayout.gap) {
            ReplayPoster(title: title, width: ReplayPoster.medium)
            VStack(alignment: .leading, spacing: StatsLayout.gap) {
                ActionButton(title: "I Liked It", systemImage: "hand.thumbsup", isProminent: false) {
                    Task { await model.feel(.liked, with: library.client) }
                }
                .focused(isOnAnswer)
                ActionButton(title: "It Was Fine", systemImage: "equal", isProminent: false) {
                    Task { await model.feel(.fine, with: library.client) }
                }
                ActionButton(title: "I Didn't Like It", systemImage: "hand.thumbsdown", isProminent: false) {
                    Task { await model.feel(.disliked, with: library.client) }
                }
            }
        }
        row {
            if model.isRanked {
                ActionButton(title: "Leave It Where It Is", systemImage: "checkmark", isProminent: false) {
                    model.ask(model.next)
                }
                takeOut
            } else {
                later
            }
        }
    }

    @ViewBuilder
    private func question(_ question: RankingQuestion, _ title: BriefTitle) -> some View {
        words("Which did you like more?", "\(Format.count(question.left, "question")) left at most.")
        HStack(alignment: .top, spacing: StatsLayout.gap) {
            choice(title, .this)
                .focused(isOnAnswer)
            choice(question.title, .that)
        }
        // Room for the poster the remote is on to rise.
        .padding(.top, StatsLayout.gap / 2)
        row {
            ActionButton(title: "Too Close to Call", systemImage: "equal", isProminent: false) {
                Task { await model.prefer(.neither, with: library.client) }
            }
            undo
            later
        }
    }

    private func choice(_ title: BriefTitle, _ preference: RankingAnswer.Preference) -> some View {
        Button {
            Task { await model.prefer(preference, with: library.client) }
        } label: {
            VStack(alignment: .leading, spacing: 10) {
                ReplayPoster(title: title, width: ReplayPoster.medium)
                Text(title.title)
                    .font(ReplayMetrics.note.weight(.semibold))
                    .lineLimit(2, reservesSpace: true)
                    .multilineTextAlignment(.leading)
                    .frame(width: ReplayPoster.medium, alignment: .leading)
            }
        }
        .buttonStyle(PosterCardStyle())
    }

    @ViewBuilder
    private func placed(_ ranking: Ranking) -> some View {
        words(
            "\(ranking.title.title) is number \(ranking.place.formatted())",
            model.ranked.count == 1
                ? "It's the first in your ranking. The next one is held against it."
                : "Out of \(model.ranked.count.formatted()). Its score is \(ranking.scored), worked out from its place."
        )
        HStack(alignment: .center, spacing: StatsLayout.gap) {
            ReplayPoster(title: ranking.title, width: ReplayPoster.medium)
            VStack(alignment: .leading, spacing: StatsLayout.gap) {
                if let next = model.next {
                    ActionButton(title: "Next: \(next.title)", systemImage: "chevron.right", isProminent: true) {
                        model.ask(next)
                    }
                    .focused(isOnAnswer)
                    undo
                } else {
                    undo.focused(isOnAnswer)
                }
                takeOut
            }
        }
    }

    @ViewBuilder
    private var nothing: some View {
        let finish = switch model.kind {
        case .movies: "Watch a movie to its end and it can be ranked here."
        case .shows: "Watch every episode of a show and it can be ranked here."
        case .anime: "Watch every episode of an anime and it can be ranked here."
        }
        if model.waitingTotal > 0 {
            words("Nothing to ask about", "The rest is put off for now. Choose one below when you like.")
        } else {
            words(model.ranked.isEmpty ? "Nothing to rank yet" : "Everything is ranked", finish)
        }
    }

    // MARK: - Parts

    private func words(_ heading: String, _ detail: String?) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(heading)
                .font(ReplayMetrics.heading)
                .accessibilityAddTraits(.isHeader)
            if let detail {
                Text(detail)
                    .font(ReplayMetrics.words)
                    .foregroundStyle(.secondary)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    /// Side by side, or one under another where they don't fit.
    private func row(@ViewBuilder _ buttons: () -> some View) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: StatsLayout.gap / 1.5, content: buttons)
            VStack(alignment: .leading, spacing: StatsLayout.gap, content: buttons)
        }
    }

    private var undo: some View {
        ActionButton(title: "Undo", systemImage: "arrow.uturn.backward", isProminent: false) {
            Task { await model.undo(with: library.client) }
        }
    }

    private var later: some View {
        ActionButton(title: "Ask Me Later", systemImage: "clock", isProminent: false) { model.putOff() }
    }

    private var takeOut: some View {
        ActionButton(title: "Take It Out", systemImage: "minus.circle", isProminent: false) {
            Task { await model.takeOut(with: library.client) }
        }
    }
}
