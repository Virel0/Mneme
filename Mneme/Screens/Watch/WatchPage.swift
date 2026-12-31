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

/// Home, Shows, Anime or Movies: the hero over rows, and on the kind pages
/// every title of the kind under them.
struct WatchPage: View {

    @Environment(Library.self)
    private var library
    @Environment(Router.self)
    private var router

    @State
    private var spotlight = TileSpotlight()

    let kind: WatchKind

    var body: some View {
        ZStack {
            TileSpotlightView(spotlight: spotlight)
                .ignoresSafeArea()

            switch library.home {
            case .loading:
                LoadingMark()
            case let .failed(error):
                FailureView(title: "Couldn't load \(kind.title)", error: error) {
                    Task { await library.load() }
                }
            case let .loaded(home):
                content(WatchSections(
                    home: library.pageHomes[kind] ?? home,
                    kind: kind,
                    kindOf: library.kind(of:),
                    becauseYouWatched: library.becauseYouWatched
                ))
            }
        }
        .environment(\.tileSpotlight, spotlight)
        .task {
            await library.loadPage(kind)
        }
    }

    @ViewBuilder
    private func content(_ sections: WatchSections) -> some View {
        ScrollView(.vertical) {
            VStack(alignment: .leading, spacing: 48) {
                if !sections.picks.isEmpty {
                    HeroBillboard(picks: sections.picks, open: router.open, play: router.play)
                        .padding(.top, HeroLayout.top)
                }
                if kind == .home {
                    WaitingDeviceNotice()
                    ReplayNotice()
                }

                // Home's watch parties come after its first row.
                ForEach(sections.rows.prefix(1)) { row in
                    tileRow(row)
                }
                if kind == .home {
                    WatchPartiesRow()
                }
                ForEach(sections.rows.dropFirst()) { row in
                    tileRow(row)
                }

                if kind == .movies {
                    CollectionsRow()
                }

                if kind != .home {
                    AllTitlesGrid(kind: kind)
                }
            }
            .padding(.bottom, 120)
            .padding(.top, sections.picks.isEmpty ? HeroLayout.top : 0)
            .overlay(alignment: .top) { PageTop() }
        }
        .scrollIndicators(.hidden)
        .scrollClipDisabled()
        .modifier(ScrollsToTopOnRequest())
        .mask { SpotlightMask(spotlight: spotlight) }
        // The page keeps its own 60-point margins, as every row does, rather
        // than tvOS's wider safe area on top of them.
        .ignoresSafeArea(edges: [.top, .horizontal])
    }

    private func tileRow(_ row: WatchSections.Row) -> some View {
        TileRow(
            title: row.title,
            items: row.items,
            shape: row.shape,
            open: { select($0, in: row) },
            goToTitle: row.shape == .landscape ? { router.open($0) } : nil,
            loops: true
        )
    }

    /// A wide tile plays what it is about; a poster opens its title.
    private func select(_ item: TitleSummary, in row: WatchSections.Row) {
        if row.shape == .landscape, let target = PlayTarget.known(for: item) {
            router.play(target)
        } else {
            router.open(item)
        }
    }
}

/// While a tile is focused, the page fades out above its row so rows
/// scrolled up past it do not draw over the spotlight's text. In window
/// points, where the spotlight's own lines are.
struct SpotlightMask: View {

    let spotlight: TileSpotlight

    var body: some View {
        GeometryReader { proxy in
            let top = proxy.frame(in: .global).minY
            let fade = TileSpotlightLayout.fade(forRowTop: spotlight.rowTop, lift: spotlight.fadeLift)
            let fadeTop = spotlight.entry == nil ? -1000 : fade.lowerBound - top
            let fadeBottom = spotlight.entry == nil ? -1000 : fade.upperBound - top

            VStack(spacing: 0) {
                Color.clear
                    .frame(height: max(0, fadeTop))
                LinearGradient(colors: [.clear, .black], startPoint: .top, endPoint: .bottom)
                    .frame(height: max(0, fadeBottom - max(0, fadeTop)))
                Color.black
            }
            .animation(.easeInOut(duration: 0.3), value: spotlight.entry == nil)
        }
        .ignoresSafeArea()
    }
}

struct FailureView: View {

    let title: String
    let error: MeleteError
    let retry: () -> Void

    var body: some View {
        ArtPage(art: "ArtCouldNotLoad", title: title, message: error.localizedDescription) {
            Button("Try Again", action: retry)
        }
    }
}
