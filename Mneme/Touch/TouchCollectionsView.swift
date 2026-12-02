//
// Mneme is free software: you can redistribute it and/or modify it under the
// terms of the GNU General Public License as published by the Free Software
// Foundation, either version 3 of the License, or (at your option) any later
// version. See LICENSE.md.
//
// Copyright (c) 2026 Mneme contributors
//

#if os(iOS)
import MeleteKit
import SwiftUI

/// Every collection the library has a film or series from, as posters.
/// Loaded as the Apple TV's page is (`CollectionsState.load`).
struct TouchCollectionsView: View {

    @Environment(Library.self)
    private var library
    @Environment(Router.self)
    private var router

    @State
    private var state: CollectionsState = .loading

    var body: some View {
        content
            .background(Color.mnemePageBackground.ignoresSafeArea())
            .navigationTitle("Collections")
            .task {
                state = await CollectionsState.load(from: library.client)
            }
            .refreshable {
                state = await CollectionsState.load(from: library.client)
            }
    }

    @ViewBuilder
    private var content: some View {
        switch state {
        case .loading:
            LoadingMark()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .failed:
            ArtPage(
                art: "ArtCouldNotLoad",
                title: "Collections Didn't Load",
                message: "Melete didn't answer. Collections need Melete 0.12 or later."
            )
        case let .loaded(collections) where collections.isEmpty:
            ArtPage(
                art: "ArtNoMatches",
                title: "No Collections Yet",
                message: "Films from one series show here together, and so do collections made in Melete."
            )
        case let .loaded(collections):
            ScrollView(.vertical) {
                VStack(alignment: .leading, spacing: 12) {
                    Text(collections.count == 1 ? "1 collection" : "\(collections.count) collections")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, TouchLayout.edge)

                    TouchPosterGrid { width in
                        ForEach(collections) { collection in
                            Button {
                                router.collection(collection.place)
                            } label: {
                                TouchPosterCard(
                                    poster: collection.poster,
                                    title: collection.name,
                                    caption: collection.counted,
                                    width: width
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(.vertical, 16)
            }
        }
    }
}

/// The Movies page's row of collections, ending in one to see them all.
/// Not there when the library has none, or Melete is older than 0.12.
struct TouchCollectionsRow: View {

    @Environment(\.horizontalSizeClass)
    private var sizeClass
    @Environment(Library.self)
    private var library
    @Environment(Router.self)
    private var router

    @State
    private var collections: [CollectionSummary] = []
    @State
    private var all = 0

    /// The widths of `TouchTileRow`'s posters, so this row matches Home's.
    private var posterWidth: CGFloat {
        sizeClass == .regular ? 150 : 112
    }

    var body: some View {
        // Always there, even empty, so its task runs: an empty Group is no
        // view at all.
        VStack(alignment: .leading, spacing: 0) {
            if !collections.isEmpty {
                TouchShelf(title: "Collections") {
                    ForEach(collections) { collection in
                        Button {
                            router.collection(collection.place)
                        } label: {
                            TouchPosterCard(
                                poster: collection.poster,
                                title: collection.name,
                                caption: collection.counted,
                                width: posterWidth
                            )
                        }
                        .buttonStyle(.plain)
                    }
                    Button {
                        router.allCollections()
                    } label: {
                        TouchPosterCard(poster: nil, title: "All Collections", caption: "\(all) in all", width: posterWidth)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .task {
            if case let .loaded(found) = await CollectionsState.load(from: library.client) {
                all = found.count
                // A row of single films isn't much of a row: the page at
                // its end has every collection.
                collections = found.filter { $0.films + $0.series > 1 }
            }
        }
    }
}

/// A collection's films and series in release order. One in the library
/// opens; one that isn't can be asked for.
struct TouchCollectionView: View {

    @Environment(Library.self)
    private var library
    @Environment(Router.self)
    private var router

    let place: TitleCollection

    @State
    private var collection: MovieCollection?
    @State
    private var failed = false
    @State
    private var requesting: DiscoverItem?

    var body: some View {
        ScrollView(.vertical) {
            VStack(alignment: .leading, spacing: 12) {
                if let collection {
                    Text(CollectionView.counted(collection.items))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, TouchLayout.edge)

                    TouchPosterGrid { width in
                        ForEach(collection.items) { item in
                            tile(item, width: width)
                        }
                    }
                } else if failed {
                    Text("This collection didn't load. Melete didn't answer.")
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, TouchLayout.edge)
                } else {
                    LoadingMark()
                        .frame(maxWidth: .infinity, minHeight: 300)
                }
            }
            .padding(.vertical, 16)
        }
        .background(Color.mnemePageBackground.ignoresSafeArea())
        .navigationTitle(collection?.name ?? place.name)
        .task {
            collection = try? await library.client.collection(place.id, made: place.made)
            failed = collection == nil
        }
        .sheet(item: $requesting) { item in
            TouchRequestView(item: item, model: nil)
        }
    }

    /// Dimmed when it isn't in the library, as on a title's page.
    private func tile(_ item: DiscoverItem, width: CGFloat) -> some View {
        let isHere = item.state == .playable && item.libraryId != nil
        return Button {
            if isHere, let id = item.libraryId {
                router.open(TitleSummary(placeholder: TitleRef(kind: item.kind, id: id), title: item.title))
            } else {
                requesting = item
            }
        } label: {
            TouchPosterCard(
                poster: item.poster,
                title: item.title,
                caption: isHere ? item.year.map(String.init) : "Not in the Library",
                width: width
            )
            .opacity(isHere ? 1 : 0.6)
        }
        .buttonStyle(.plain)
        .accessibilityHint(isHere ? "" : "Asks for it")
    }
}
#endif
