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

/// A title's page: its facts, what Play does, and for a series its seasons
/// and episodes with how far through each one is.
@MainActor
@Observable
final class TitleModel {

    private(set) var summary: TitleSummary
    private(set) var movie: MovieDetail?
    private(set) var series: SeriesDetail?
    private(set) var target: PlayTarget?
    private(set) var error: MeleteError?

    /// Progress by file id.
    private(set) var progress: [Int: ProgressEntry] = [:]

    private(set) var selectedSeason: Int?
    private(set) var seasons: [Int: Season] = [:]

    private(set) var credits: Credits?
    private(set) var extras: [Extra] = []
    /// Whether everything on the page has been asked for, extras included.
    private(set) var isLoaded = false
    /// The trailer to play behind the header, chosen as Melete chooses the
    /// hero's; nil for a clip of the title instead.
    private(set) var headerTrailer: Int?
    /// The collections the title is in, each with its films and series.
    private(set) var collections: [MovieCollection] = []
    /// Titles in the library like this one: the AI's picks when Melete has
    /// them on, else its own.
    private(set) var similar: [AiPick] = []
    /// What is in the movie's file, for the details at the foot of the page.
    private(set) var fileInfo: FileInfo?
    /// This account's Skip filler for the series: nil for a series without
    /// filler data, or from a Melete without the switch.
    private(set) var skipFiller: Bool?

    private let library: Library
    private var client: MeleteClient {
        library.client
    }

    init(summary: TitleSummary, library: Library) {
        self.summary = summary
        self.library = library
    }

    /// Seasons in the order they are listed, Specials last, leaving out those
    /// with nothing on disk.
    var seasonList: [SeasonSummary] {
        (series?.seasons ?? []).filter { $0.available > 0 }.sorted(by: SeasonSummary.playOrder)
    }

    // MARK: - Loading

    func load() async {
        do {
            switch summary.kind {
            case .movie:
                let movie = try await client.movie(summary.ref.id)
                self.movie = movie
                summary = summary.completed(with: movie)
            case .series:
                let series = try await client.series(summary.ref.id)
                self.series = series
                summary = summary.completed(with: series)
            }
            await loadProgress()
            await findTarget()

            if summary.kind == .series {
                await select(season: target?.season ?? seasonList.first?.season)
                await loadSkipFiller()
            }
            await loadMore()
        } catch {
            self.error = error
        }
    }

    private func loadSkipFiller() async {
        guard series?.fillerSource != nil else { return }
        skipFiller = try? await client.skipFiller(series: summary.ref.id).skipFiller
    }

    /// Turns Skip filler on or off for this series: the next episode, and
    /// Next Up, pass over the episodes its filler data marks as filler.
    func setSkipFiller(_ on: Bool) async {
        guard let was = skipFiller else { return }
        skipFiller = on
        do {
            skipFiller = try await client.setSkipFiller(series: summary.ref.id, on).skipFiller
        } catch {
            skipFiller = was
        }
    }

    /// What sits under the header and the episodes: who made it, its
    /// extras, the films it belongs with, and its file.
    private func loadMore() async {
        let ref = summary.ref
        async let credits = try? client.credits(ref.kind, ref.id)
        async let extras = try? client.extras(ref.kind, ref.id)
        async let similar = try? client.similarTitles(ref.kind, ref.id)
        async let file: FileInfo? = if let id = movie?.files.first?.id {
            try? await client.fileInfo(id)
        } else {
            nil
        }

        self.credits = await credits
        self.extras = await extras ?? []
        fileInfo = await file
        headerTrailer = await sharpTrailer()
        isLoaded = true
        self.similar = await (similar)?.items.filter { !$0.requestable && $0.id != nil } ?? []
        collections = await Self.collections(self.credits?.allCollections ?? [], from: client)
    }

    /// Each collection's films and series, asked for together and kept in
    /// the credits' order; one that can't be fetched is left out.
    static func collections(_ places: [TitleCollection], from client: MeleteClient) async -> [MovieCollection] {
        await withTaskGroup(of: (Int, MovieCollection?).self) { group in
            for (index, place) in places.enumerated() {
                group.addTask { await (index, try? client.collection(place.id, made: place.made)) }
            }
            var found: [(Int, MovieCollection)] = []
            for await (index, collection) in group {
                if let collection {
                    found.append((index, collection))
                }
            }
            return found.sorted { $0.0 < $1.0 }.map(\.1)
        }
    }

    /// The title's trailer when it is sharp enough to stand in for the title,
    /// by Melete's rule for the hero: at least 1080 lines tall, or as tall as
    /// the title's own tallest file where that is lower. A trailer not
    /// measured yet counts. For a series, the episode a clip would play is
    /// the title's file.
    private func sharpTrailer() async -> Int? {
        guard let trailer = extras.first(where: { $0.kind == "trailer" }) else { return nil }
        guard let trailerHeight = await Self.height(of: try? client.fileInfo(trailer.id)) else { return trailer.id }

        var titleHeights: [Int] = []
        if let movie {
            for file in movie.files {
                let info = file.id == movie.files.first?.id ? fileInfo : try? await client.fileInfo(file.id)
                if let height = Self.height(of: info) {
                    titleHeights.append(height)
                }
            }
        } else if let file = target?.fileID, let height = await Self.height(of: try? client.fileInfo(file)) {
            titleHeights.append(height)
        }
        let needed = min(1080, titleHeights.max() ?? 1080)
        return trailerHeight >= needed ? trailer.id : nil
    }

    private static func height(of info: FileInfo?) -> Int? {
        info?.media?.video.compactMap(\.height).max()
    }

    /// Start over from the beginning, offered beside a Resume.
    var restartTarget: PlayTarget? {
        guard let target, !target.restarts, target.label.hasPrefix("Resume") else { return nil }
        return PlayTarget(
            fileID: target.fileID,
            label: "From the Start",
            title: target.title,
            season: target.season,
            episode: target.episode,
            restarts: true
        )
    }

    func target(for extra: Extra) -> PlayTarget {
        PlayTarget(fileID: extra.id, label: extra.title, title: summary.ref, season: nil, episode: nil, restarts: true)
    }

    private func loadProgress() async {
        guard let entries = try? await client.progress(summary.kind, summary.ref.id) else { return }
        progress = Dictionary(entries.map { ($0.fileId, $0) }, uniquingKeysWith: { first, _ in first })
    }

    /// What the home says if the title is being watched, else the movie's
    /// own progress, else the first thing on disk.
    private func findTarget() async {
        let watching = library.watchingEntry(for: summary.ref) ?? summary
        if let known = PlayTarget.known(for: watching) {
            target = known
            return
        }
        if let movie, let file = movie.files.first {
            target = movieTarget(movie, file: file)
            return
        }
        target = try? await PlayTarget.lookUp(for: summary, client: client)
    }

    private func movieTarget(_ movie: MovieDetail, file: MediaFile) -> PlayTarget {
        let entry = progress[file.id]
        let label: String = if let entry, !entry.watched, entry.positionSeconds > 0 {
            ["Resume", Format.timeLeft(position: entry.positionSeconds, duration: entry.durationSeconds, watched: false)]
                .compactMap(\.self).joined(separator: " · ")
        } else if entry?.watched == true {
            "Play Again"
        } else {
            movie.runtimeMinutes.flatMap(Format.runtime(minutes:)).map { "Play · \($0)" } ?? "Play"
        }
        return PlayTarget(
            fileID: file.id,
            label: label,
            title: summary.ref,
            season: nil,
            episode: nil,
            restarts: entry?.watched == true
        )
    }

    func select(season: Int?) async {
        guard let season else { return }
        selectedSeason = season
        guard seasons[season] == nil else { return }
        if let loaded = try? await client.season(season, ofSeries: summary.ref.id) {
            seasons[season] = loaded
        }
    }

    // MARK: - Episodes

    func target(for episode: Episode, season: Int) -> PlayTarget? {
        guard let file = episode.files.first else { return nil }
        let entry = progress[file.id]
        return PlayTarget(
            fileID: file.id,
            label: Format.episodeCode(season: season, episode: episode.episode) ?? "Play",
            title: summary.ref,
            season: season,
            episode: episode.episode,
            restarts: entry?.watched == true
        )
    }

    func isWatched(_ episode: Episode) -> Bool {
        episode.files.contains { progress[$0.id]?.watched == true }
    }

    /// How far through, 0 to 1; nil when not started or already watched.
    func fraction(_ episode: Episode) -> Double? {
        guard let file = episode.files.first, let entry = progress[file.id], !entry.watched,
              let duration = entry.durationSeconds, duration > 0, entry.positionSeconds > 0
        else { return nil }
        return min(entry.positionSeconds / duration, 1)
    }

    // MARK: - Marking watched

    var isTitleWatched: Bool {
        switch summary.kind {
        case .movie:
            movie?.files.contains { progress[$0.id]?.watched == true } ?? false
        case .series:
            !seasonList.isEmpty && seasonList.allSatisfy { isSeasonWatched($0.season) }
        }
    }

    /// Known only for loaded seasons; an unloaded one counts as not watched.
    func isSeasonWatched(_ season: Int) -> Bool {
        guard let episodes = seasons[season]?.episodes.filter({ !$0.files.isEmpty }), !episodes.isEmpty else { return false }
        return episodes.allSatisfy(isWatched)
    }

    func setTitleWatched(_ watched: Bool) async {
        switch summary.kind {
        case .movie:
            for file in movie?.files ?? [] {
                _ = try? await client.setWatched(file: file.id, watched)
            }
        case .series:
            _ = try? await client.setWatched(series: summary.ref.id, watched)
        }
        await refreshAfterMarking()
    }

    func setSeasonWatched(_ season: Int, _ watched: Bool) async {
        _ = try? await client.setWatched(series: summary.ref.id, season: season, watched)
        await refreshAfterMarking()
    }

    func setWatched(_ episode: Episode, _ watched: Bool) async {
        for file in episode.files {
            _ = try? await client.setWatched(file: file.id, watched)
        }
        await refreshAfterMarking()
    }

    private func refreshAfterMarking() async {
        await loadProgress()
        // What Play does depends on what was watched, and so do the home's
        // Continue Watching and Next Up.
        await library.load()
        await findTarget()
    }
}
