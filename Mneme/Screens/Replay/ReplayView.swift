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

/// A year of films, shows and anime as a story of cards, over the posters of
/// what was watched most. Next goes on and Back goes back; it plays by
/// itself only when asked to. On a touch screen a tap on the card's right
/// goes on and on its left goes back, too.
struct ReplayView: View {

    @Environment(Library.self)
    private var library
    @Environment(\.accessibilityReduceMotion)
    private var reduceMotion
    @Environment(\.scenePhase)
    private var scenePhase

    /// The year to open on; nil for the latest.
    let year: Int?

    @State
    private var model = ReplayModel()
    @FocusState
    private var focus: ReplayFocus?

    var body: some View {
        ZStack {
            Color.mnemePageBackground.ignoresSafeArea()

            switch model.state {
            case .loading:
                LoadingMark()
            case let .failed(error):
                FailureView(title: "Couldn't load your Replay", error: error) {
                    Task { await load(model.asked) }
                }
            case let .empty(year, message):
                ArtPage(art: "ArtNoMatches", title: "Your Replay", message: message) {
                    #if os(tvOS)
                    yearMenu(at: year)
                    #endif
                }
            case let .story(story):
                if let card = model.card {
                    stage(card, of: story)
                }
            }
        }
        .task {
            await load(year)
        }
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .toolbar {
            if let shown, hasOtherYears(than: shown) {
                ToolbarItem(placement: .topBarTrailing) {
                    yearMenu(at: shown)
                }
            }
        }
        #endif
    }

    #if os(iOS)
    /// The year on show, with a story or without.
    private var shown: Int? {
        switch model.state {
        case let .story(story): story.year
        case let .empty(year, _): year
        case .loading, .failed: nil
        }
    }
    #endif

    private func hasOtherYears(than year: Int) -> Bool {
        model.years.contains { $0 != year }
    }

    /// The years to look back at, while there is another.
    @ViewBuilder
    private func yearMenu(at year: Int?) -> some View {
        if let year, hasOtherYears(than: year) {
            YearMenu(years: model.years, current: year) { year in
                Task { await load(year) }
            }
        }
    }

    /// The old words go before the new ones come, so they are never read
    /// through each other.
    private static let turn = AnyTransition.asymmetric(
        insertion: .opacity.animation(.easeOut(duration: 0.35).delay(0.15)),
        removal: .opacity.animation(.easeIn(duration: 0.15))
    )

    private func load(_ year: Int?) async {
        await model.load(year, with: library.client)
        if case let .story(story) = model.state {
            library.replay.seen(story.year)
            focus = .next
        }
    }

    private func stage(_ card: ReplayCard, of story: YearReplay) -> some View {
        ZStack {
            ReplayBackdrop(poster: card.picture(in: story))
                .animation(motion, value: model.at)

            VStack(spacing: ReplayMetrics.spacing) {
                progress
                ReplayCardView(card: card, story: story, guessed: model.guessed, guess: guess, focus: $focus)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .id(model.at)
                    .transition(Self.turn)
                    .modifier(TurnsByTouch(model: model))
                controls(for: story)
            }
            .padding(.horizontal, ReplayMetrics.edge)
            .padding(.vertical, ReplayMetrics.vertical)
            .animation(motion, value: model.at)
        }
        #if os(tvOS)
        .ignoresSafeArea()
        #endif
        .onPlayPauseCommand { model.isPlaying.toggle() }
        .onChange(of: model.at) {
            // A question is answered on its posters; every other card is
            // passed with Next.
            if case .guess = model.card, model.guessed == nil {
                focus = .title(0)
            } else if focus != .play, focus != .back || model.at == 0 {
                focus = .next
            }
        }
        // Out of sight, it waits.
        .onChange(of: scenePhase) { _, phase in
            if phase != .active {
                model.isPlaying = false
            }
        }
        .task(id: Turn(at: model.at, isPlaying: model.isPlaying)) {
            guard model.isPlaying else { return }
            try? await Task.sleep(for: model.cardTime)
            guard !Task.isCancelled else { return }
            if model.isLast {
                model.isPlaying = false
            } else {
                model.next()
            }
        }
    }

    private struct Turn: Equatable {
        let at: Int
        let isPlaying: Bool
    }

    private var motion: Animation? {
        reduceMotion ? nil : .easeInOut(duration: 0.4)
    }

    private func guess(_ title: BriefTitle) {
        model.guess(title)
        focus = .next
    }

    /// How far through the story this is: a bar for each card.
    private var progress: some View {
        HStack(spacing: ReplayMetrics.progressSpacing) {
            ForEach(model.cards.indices, id: \.self) { index in
                Capsule()
                    .fill(.white.opacity(index <= model.at ? 0.9 : 0.25))
                    .frame(height: ReplayMetrics.progressHeight)
            }
        }
        .accessibilityElement()
        .accessibilityLabel("Card \(model.at + 1) of \(model.cards.count)")
    }

    private func controls(for story: YearReplay) -> some View {
        HStack(spacing: ReplayMetrics.buttonSpacing) {
            ActionButton(title: "Back", systemImage: "chevron.left", isProminent: false) { model.back() }
                .disabled(model.at == 0)
                .opacity(model.at == 0 ? 0.4 : 1)
                .focused($focus, equals: .back)
            ActionButton(
                title: model.isLast ? "Start Over" : "Next",
                systemImage: model.isLast ? "arrow.counterclockwise" : "chevron.right",
                isProminent: true
            ) { model.next() }
                .focused($focus, equals: .next)
            ActionButton(
                title: model.isPlaying ? "Pause" : "Play",
                systemImage: model.isPlaying ? "pause.fill" : "play.fill",
                isProminent: false
            ) { model.isPlaying.toggle() }
                .focused($focus, equals: .play)
            #if os(tvOS)
            yearMenu(at: story.year)
            #endif
        }
        .focusSection()
    }
}

/// On a touch screen a tap turns the card, on or back by its side; so does a
/// swipe. The remote has the buttons.
private struct TurnsByTouch: ViewModifier {

    let model: ReplayModel

    #if os(iOS)
    /// The card's own: in a window it is narrower than the screen.
    @State
    private var width: CGFloat = 0
    #endif

    func body(content: Content) -> some View {
        #if os(iOS)
        content
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
            .contentShape(Rectangle())
            .gesture(tap.exclusively(before: swipe))
        #else
        content
        #endif
    }

    #if os(iOS)
    private var tap: some Gesture {
        SpatialTapGesture().onEnded { turn(isBack: $0.location.x < width * 0.35) }
    }

    private var swipe: some Gesture {
        DragGesture(minimumDistance: 40).onEnded { drag in
            guard abs(drag.translation.width) > abs(drag.translation.height) else { return }
            turn(isBack: drag.translation.width > 0)
        }
    }

    private func turn(isBack: Bool) {
        if isBack {
            model.back()
        } else if !model.isLast {
            model.next()
        }
    }
    #endif
}

private struct YearMenu: View {

    let years: [Int]
    let current: Int
    let choose: (Int) -> Void

    var body: some View {
        Menu {
            ForEach(years, id: \.self) { year in
                Button(String(year)) { choose(year) }
            }
        } label: {
            Label(String(current), systemImage: "calendar")
                .labelStyle(.titleAndIcon)
        }
        .accessibilityLabel("Year, \(String(current))")
    }
}

/// Where the remote is: a control, or one of the guess's posters.
enum ReplayFocus: Hashable {
    case back
    case next
    case play
    case title(Int)
}

/// The card's poster, blurred and dimmed to a colour of its own behind the
/// words, which stay readable on any of them.
private struct ReplayBackdrop: View {

    let poster: String?

    var body: some View {
        Color.mnemePageBackground
            .overlay {
                if let poster {
                    ArtworkImage(path: poster) { Color.clear }
                        .blur(radius: ReplayMetrics.blur, opaque: true)
                        .opacity(0.42)
                        .id(poster)
                        .transition(.opacity)
                }
            }
            .overlay {
                LinearGradient(
                    colors: [.mnemePageBackground.opacity(0.5), .clear, .mnemePageBackground.opacity(0.75)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
            .clipped()
            .ignoresSafeArea()
            .accessibilityHidden(true)
    }
}

enum ReplayMetrics {
    #if os(tvOS)
    static let edge: CGFloat = 120
    static let vertical: CGFloat = 70
    static let spacing: CGFloat = 40
    static let buttonSpacing: CGFloat = 24
    static let progressSpacing: CGFloat = 10
    static let progressHeight: CGFloat = 6
    static let blur: CGFloat = 70
    static let big = Font.system(size: 170, weight: .heavy)
    static let unit = Font.system(size: 52, weight: .bold)
    static let heading = Font.system(size: 60, weight: .bold)
    static let words = Font.title3
    static let note = Font.callout
    #else
    static let edge: CGFloat = 20
    static let vertical: CGFloat = 12
    static let spacing: CGFloat = 20
    static let buttonSpacing: CGFloat = 10
    static let progressSpacing: CGFloat = 4
    static let progressHeight: CGFloat = 3
    static let blur: CGFloat = 40
    static let big = Font.system(size: 84, weight: .heavy)
    static let unit = Font.title2.bold()
    static let heading = Font.title.bold()
    static let words = Font.body
    static let note = Font.footnote
    #endif
}
