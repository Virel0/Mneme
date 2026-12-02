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

/// Every collection the library has a film or series from, by name: TMDB's
/// and those made in Melete (Melete 0.12). Opened from the end of the
/// Movies page's row of them.
struct CollectionsView: View {

    @Environment(Library.self)
    private var library
    @Environment(Router.self)
    private var router

    @State
    private var state: CollectionsState = .loading

    private static let columns: CGFloat = 7

    private var tileWidth: CGFloat {
        RowLayout.baseWidth(columns: Self.columns)
    }

    var body: some View {
        ScrollView(.vertical) {
            VStack(alignment: .leading, spacing: 48) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Collections")
                        .font(.system(size: 56, weight: .heavy))
                    if case let .loaded(collections) = state {
                        Text(collections.count == 1 ? "1 collection" : "\(collections.count) collections")
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.horizontal, RowLayout.edge)

                switch state {
                case .loading:
                    LoadingMark()
                        .frame(maxWidth: .infinity, minHeight: 600)
                case .failed:
                    Text("Collections didn't load. Melete didn't answer; they need Melete 0.12 or later.")
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, RowLayout.edge)
                case let .loaded(collections):
                    LazyVGrid(
                        columns: Array(repeating: GridItem(.fixed(tileWidth), spacing: RowLayout.spacing), count: Int(Self.columns)),
                        alignment: .leading,
                        spacing: TileSpotlightLayout.gridRowSpacing
                    ) {
                        ForEach(collections) { collection in
                            Button {
                                router.collection(collection.place)
                            } label: {
                                PosterCard(poster: collection.poster, title: collection.name, caption: collection.counted)
                            }
                            .buttonStyle(PosterCardStyle())
                        }
                    }
                    .padding(.horizontal, RowLayout.edge)
                    .focusSection()
                }
            }
            .padding(.vertical, 80)
        }
        .background(PageBackground())
        .task {
            state = await CollectionsState.load(from: library.client)
        }
    }
}

/// The Movies page's row of collections, ending in one to see them all.
/// Not there when the library has none, or Melete is older than 0.12.
struct CollectionsRow: View {

    @Environment(Library.self)
    private var library
    @Environment(Router.self)
    private var router

    @State
    private var collections: [CollectionSummary] = []
    @State
    private var all = 0

    var body: some View {
        // Always there, even empty, so its task runs: an empty Group is no
        // view at all.
        VStack(alignment: .leading, spacing: 0) {
            if !collections.isEmpty {
                VStack(alignment: .leading, spacing: RowLayout.headingSpacing) {
                    Text("Collections")
                        .font(.title3.weight(.semibold))
                        .padding(.horizontal, RowLayout.edge)
                    ScrollView(.horizontal, showsIndicators: false) {
                        LazyHStack(alignment: .top, spacing: RowLayout.spacing) {
                            ForEach(collections) { collection in
                                Button {
                                    router.collection(collection.place)
                                } label: {
                                    PosterCard(poster: collection.poster, title: collection.name, caption: collection.counted)
                                }
                                .buttonStyle(PosterCardStyle())
                            }
                            Button {
                                router.allCollections()
                            } label: {
                                PosterCard(poster: nil, title: "All Collections", caption: "\(all) in all")
                            }
                            .buttonStyle(PosterCardStyle())
                        }
                        .padding(.vertical, RowLayout.verticalPadding)
                    }
                    .safeAreaPadding(.horizontal, RowLayout.edge)
                    .scrollClipDisabled()
                    .focusSection()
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
struct CollectionView: View {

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

    private static let columns: CGFloat = 7

    private var tileWidth: CGFloat {
        RowLayout.baseWidth(columns: Self.columns)
    }

    var body: some View {
        ScrollView(.vertical) {
            VStack(alignment: .leading, spacing: 48) {
                VStack(alignment: .leading, spacing: 8) {
                    Text(collection?.name ?? place.name)
                        .font(.system(size: 56, weight: .heavy))
                    if let collection {
                        Text(Self.counted(collection.items))
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.horizontal, RowLayout.edge)

                if let collection {
                    LazyVGrid(
                        columns: Array(repeating: GridItem(.fixed(tileWidth), spacing: RowLayout.spacing), count: Int(Self.columns)),
                        alignment: .leading,
                        spacing: TileSpotlightLayout.gridRowSpacing
                    ) {
                        ForEach(collection.items) { item in
                            Button {
                                if item.state == .playable, let id = item.libraryId {
                                    router.open(TitleSummary(placeholder: TitleRef(kind: item.kind, id: id), title: item.title))
                                } else {
                                    requesting = item
                                }
                            } label: {
                                PosterCard(
                                    poster: item.poster,
                                    title: item.title,
                                    caption: item.state == .playable ? item.year.map(String.init) : "Not in the Library"
                                )
                            }
                            .buttonStyle(PosterCardStyle())
                        }
                    }
                    .padding(.horizontal, RowLayout.edge)
                    .focusSection()
                } else if failed {
                    Text("This collection didn't load. Melete didn't answer.")
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, RowLayout.edge)
                } else {
                    LoadingMark()
                        .frame(maxWidth: .infinity, minHeight: 600)
                }
            }
            .padding(.vertical, 80)
        }
        .background(PageBackground())
        .task {
            collection = try? await library.client.collection(place.id, made: place.made)
            failed = collection == nil
        }
        .fullScreenCover(item: $requesting) { item in
            RequestView(item: item, model: nil)
        }
    }

    /// "4 titles in the library", or with some to ask for, "3 of 5 in the
    /// library".
    static func counted(_ items: [DiscoverItem]) -> String {
        let here = items.count { $0.state == .playable }
        if here == items.count {
            return here == 1 ? "1 title in the library" : "\(here) titles in the library"
        }
        return "\(here) of \(items.count) in the library"
    }
}

/// The Collections page's list, loaded the same on both layouts.
enum CollectionsState {
    case loading
    case failed
    case loaded([CollectionSummary])

    static func load(from client: MeleteClient) async -> CollectionsState {
        guard let collections = try? await client.collections() else { return .failed }
        return .loaded(collections)
    }
}

extension CollectionSummary {

    /// "3 films and a series", as Melete counts them.
    var counted: String {
        let filmCount: String? = switch films {
        case 0: nil
        case 1: "1 film"
        default: "\(films) films"
        }
        let seriesCount: String? = switch series {
        case 0: nil
        case 1: filmCount == nil ? "1 series" : "a series"
        default: "\(series) series"
        }
        return [filmCount, seriesCount].compactMap(\.self).joined(separator: " and ")
    }
}
