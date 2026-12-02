//
// Mneme is free software: you can redistribute it and/or modify it under the
// terms of the GNU General Public License as published by the Free Software
// Foundation, either version 3 of the License, or (at your option) any later
// version. See LICENSE.md.
//
// Copyright (c) 2026 Mneme contributors
//

import Foundation

/// A video file of a movie or an episode.
public struct MediaFile: Codable, Hashable, Sendable, Identifiable {
    public let id: Int
    public let path: String
    public let size: Int
    public let modifiedAt: Int
}

public struct MovieDetail: Codable, Hashable, Sendable, Identifiable {
    public let id: Int
    public let library: String
    public let title: String
    public let originalTitle: String?
    public let year: Int?
    public let overview: String?
    public let runtimeMinutes: Int?
    public let genres: [String]
    public let tmdbId: Int?
    public let imdbId: String?
    public let poster: String?
    public let backdrop: String?
    public let textlessBackdrop: String?
    public let logo: String?
    public let backdropFocus: Focus?
    public let textlessBackdropFocus: Focus?
    /// `matched`, `unmatched`, `ambiguous`, or nil until matching has run.
    public let matchStatus: String?
    public let files: [MediaFile]
    /// Set when the film's copy plays at 48 frames a second or more, which
    /// may stutter. Nil otherwise, and from a server older than the field.
    public let highFrameRate: HighFrameRate?
}

/// A film whose copy plays at a high frame rate.
public struct HighFrameRate: Codable, Hashable, Sendable {
    /// The highest frame rate of the film's files.
    public let fps: Double
    /// Whether high frame rate copies are wanted for this film. False: most
    /// likely made up from the film's own 24, so another copy is worth
    /// looking for.
    public let allowed: Bool
}

public struct SeriesDetail: Codable, Hashable, Sendable, Identifiable {
    public let id: Int
    public let library: String
    public let title: String
    public let originalTitle: String?
    public let year: Int?
    public let overview: String?
    public let status: String?
    public let genres: [String]
    public let tmdbId: Int?
    public let tvdbId: Int?
    public let imdbId: String?
    public let poster: String?
    public let backdrop: String?
    public let textlessBackdrop: String?
    public let logo: String?
    public let backdropFocus: Focus?
    public let textlessBackdropFocus: Focus?
    public let matchStatus: String?
    public let seasons: [SeasonSummary]
    /// Where its episodes' filler marks come from; nil when the filler data
    /// doesn't have the series, or from a Melete before 0.12.
    public let fillerSource: FillerSource?
    /// Files in the series' folder whose season and episode could not be read.
    public let unparsedFiles: [MediaFile]
}

public struct SeasonSummary: Codable, Hashable, Sendable, Identifiable {
    /// 0 is Specials.
    public let season: Int
    public let episodes: Int
    /// Episodes with a file on disk.
    public let available: Int

    public var id: Int {
        season
    }
}

public struct Season: Codable, Hashable, Sendable {
    public let season: Int
    public let episodes: [Episode]
}

public struct Episode: Codable, Hashable, Sendable, Identifiable {
    public let episode: Int
    public let name: String?
    public let overview: String?
    public let airDate: String?
    public let runtimeMinutes: Int?
    public let still: String?
    public let files: [MediaFile]
    /// What the series' filler data says the episode is (Melete 0.12):
    /// `filler`, `mixed`, `anime-canon` or `canon`; nil without a mark.
    public let filler: String?

    public var id: Int {
        episode
    }

    public var fillerMark: FillerMark? {
        filler.flatMap(FillerMark.init(rawValue:))
    }
}

/// A long anime's episode as its filler data has it. Mixed and anime canon
/// episodes are story.
public enum FillerMark: String, Sendable {
    case filler
    case mixed
    case animeCanon = "anime-canon"
    case canon
}

/// Where a series' filler marks come from, and the credit to show beside
/// them (Melete 0.12).
public struct FillerSource: Codable, Hashable, Sendable {

    public struct Licence: Codable, Hashable, Sendable {
        public let name: String
        public let url: String
    }

    /// FillerLists.
    public let name: String
    /// The dataset's page.
    public let url: String
    /// The credit the data asks for, wherever its marks are shown.
    public let credit: String
    public let licence: Licence
    /// YYYY-MM-DD: when the copy Melete ships was last updated.
    public let updated: String
}

public struct TitleArtwork: Codable, Hashable, Sendable {
    public let poster: String?
    public let backdrop: String?
    public let backdropFocus: Focus?
    public let textlessBackdrop: String?
    public let textlessBackdropFocus: Focus?
    public let logo: String?
}

/// One title in a movie or series list.
public struct ListItem: Codable, Hashable, Sendable, Identifiable {
    public let id: Int
    public let title: String
    public let year: Int?
    public let poster: String?
    public let matched: Bool
    public let addedAt: Int?
    public let unwatchedEpisodes: Int?
}

public struct Page<Item: Codable & Hashable & Sendable>: Codable, Hashable, Sendable {
    public let total: Int
    public let items: [Item]
}

public struct Genre: Codable, Hashable, Sendable {
    public let name: String
    public let movies: Int
    public let series: Int
}

public struct ProgressEntry: Codable, Hashable, Sendable {
    public let fileId: Int
    public let positionSeconds: Double
    public let durationSeconds: Double?
    public let watched: Bool
    public let playCount: Int
    public let updatedAt: Int
}

public struct Progress: Codable, Hashable, Sendable {
    /// 0 once watched, so the next play starts over.
    public let positionSeconds: Double
    public let durationSeconds: Double?
    public let watched: Bool
    public let playCount: Int
}

public struct WatchedRequest: Codable, Sendable {
    public let watched: Bool
}

public struct SeriesWatchedRequest: Codable, Sendable {
    public let watched: Bool
    /// Only this season (0 for Specials); nil for the whole series.
    public let season: Int?
}

public struct SeriesWatched: Codable, Sendable {
    /// How many files this changed.
    public let changed: Int
}

public struct Favourite: Codable, Hashable, Sendable {
    public let kind: TitleKind
    public let id: Int
    public let addedAt: Int
    public let title: String
    public let year: Int?
    public let poster: String?
    public let matched: Bool
    /// Whether the title is in the library now.
    public let present: Bool
}

public struct FavouriteList: Codable, Hashable, Sendable {
    public let total: Int
    public let version: Int
    public let items: [Favourite]
}

/// Whether Next Up and the next episode pass over a series' filler for
/// this account: off until turned on.
public struct SkipFillerState: Codable, Hashable, Sendable {
    public let skipFiller: Bool

    public init(skipFiller: Bool) {
        self.skipFiller = skipFiller
    }
}

public struct FavouriteState: Codable, Hashable, Sendable {
    public let favourite: Bool
    public let addedAt: Int?
}
