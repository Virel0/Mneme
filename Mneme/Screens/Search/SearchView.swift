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

/// Search: the system keyboard over results in rows.
struct SearchView: View {

    @Environment(Library.self)
    private var library
    @Environment(Router.self)
    private var router

    @State
    private var model: SearchModel?
    @State
    private var query = ""
    /// The title the request page is open for.
    @State
    private var requesting: DiscoverItem?

    var body: some View {
        ScrollView(.vertical) {
            if let model {
                VStack(alignment: .leading, spacing: 48) {
                    if query.trimmingCharacters(in: .whitespaces).isEmpty {
                        start(model)
                    } else {
                        found(model)
                    }
                }
                .padding(.vertical, 40)
                // Held to the left: with no rows to fill the width, the
                // page centred what was left.
                .frame(maxWidth: .infinity, alignment: .leading)
                .overlay(alignment: .top) { PageTop() }
            }
        }
        .scrollClipDisabled()
        .modifier(ScrollsToTopOnRequest())
        .searchable(text: $query, prompt: "Movies, shows, or describe what you want")
        // The system draws the field and keyboard at the top of the view,
        // where the tab strip floats; the view starts below the strip instead.
        .padding(.top, HeroLayout.top)
        // Urania behind the page while nothing matches, lowered so she
        // starts beneath the keyboard; above her is the page's own colour.
        .background {
            if showsNoMatches {
                ArtBackdrop(art: "ArtNoMatches")
                    .offset(y: 240)
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.4), value: showsNoMatches)
        .task {
            let model = SearchModel(client: library.client)
            self.model = model
            await model.loadStart()
        }
        .task(id: query) {
            await model?.search(query)
        }
        .fullScreenCover(item: $requesting) { item in
            RequestView(item: item, model: model)
        }
    }

    /// A search that came back with nothing anywhere.
    private var showsNoMatches: Bool {
        guard let model, !query.trimmingCharacters(in: .whitespaces).isEmpty else { return false }
        let results = model.results
        return results.movies.isEmpty && results.shows.isEmpty && results.elsewhere.isEmpty
            && !model.isSearching && model.ai == nil
    }

    // MARK: - Before typing

    @ViewBuilder
    private func start(_ model: SearchModel) -> some View {
        // The stream's copy once it has sent one: it follows each request
        // as it downloads.
        let requests = library.requests ?? model.requests
        if !requests.isEmpty {
            RequestRow(title: "Your Requests", requests: requests, model: model)
        }
        if let trending = model.trending {
            if trending.isEmpty {
                MeleteGapNotice(
                    feature: "Trending",
                    detail: "Shown once discovery is turned on in Melete (MELETE_DISCOVERY)."
                )
            } else {
                DiscoverRow(title: "Trending", items: trending) { requesting = $0 }
            }
        }
    }

    // MARK: - Results

    @ViewBuilder
    private func found(_ model: SearchModel) -> some View {
        if model.aiEnabled {
            askButton(model)
        }

        if let ai = model.ai {
            if !ai.movies.isEmpty {
                TileRow(title: "Movies for \u{201C}\(ai.query)\u{201D}", items: ai.movies, shape: .portrait) { summary in
                    model.noteOpened(summary)
                    router.open(summary)
                }
            }
            if !ai.shows.isEmpty {
                TileRow(title: "Shows for \u{201C}\(ai.query)\u{201D}", items: ai.shows, shape: .portrait) { summary in
                    model.noteOpened(summary)
                    router.open(summary)
                }
            }
            if ai.movies.isEmpty, ai.shows.isEmpty {
                Text("Nothing in the library fits that description.")
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, RowLayout.edge)
            }
        }

        let results = model.results
        if !results.movies.isEmpty {
            TileRow(title: "Movies", items: results.movies, shape: .portrait, open: router.open)
        }
        if !results.shows.isEmpty {
            TileRow(title: "Shows", items: results.shows, shape: .portrait, open: router.open)
        }
        if !results.elsewhere.isEmpty {
            DiscoverRow(title: "Not in the Library", items: results.elsewhere) { requesting = $0 }
        }
        if showsNoMatches {
            Text("No matches for \u{201C}\(query)\u{201D}.")
                .font(.title3)
                .frame(maxWidth: 760, alignment: .leading)
                .padding(.horizontal, RowLayout.edge)
                .padding(.top, 60)
        }
    }

    @ViewBuilder
    private func askButton(_ model: SearchModel) -> some View {
        HStack(spacing: 24) {
            HeroActionButton(
                title: model.isAsking ? "Asking…" : "Find by Description",
                systemImage: "sparkles",
                isProminent: false
            ) {
                Task { await model.ask(query) }
            }
            .disabled(model.isAsking)

            if let error = model.aiError {
                Text(error)
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, RowLayout.edge)
    }
}
