//
// Mneme is free software: you can redistribute it and/or modify it under the
// terms of the GNU General Public License as published by the Free Software
// Foundation, either version 3 of the License, or (at your option) any later
// version. See LICENSE.md.
//
// Copyright (c) 2026 Mneme contributors
//

import Foundation

public struct AiAbout: Codable, Sendable {
    /// On once an admin sets an OpenRouter key or turns on the server's
    /// local AI, for any of its features.
    public let enabled: Bool
    /// Each feature, on only when it will answer (Melete 0.16).
    public let features: AiFeatures?
}

public struct AiFeatures: Codable, Sendable {
    /// Finding movies and series by description.
    public let search: AiFeatureState
}

public struct AiFeatureState: Codable, Sendable {
    /// Whether it can be asked for now, and will answer.
    public let available: Bool
    /// `local` for the server's own AI, with nothing sent anywhere, or
    /// `openrouter`; nil when it isn't available.
    public let engine: String?
}

public struct AiSearchRequest: Codable, Sendable {
    /// `movies` or `series`.
    public let kind: String
    /// What someone is in the mood for, in their own words.
    public let query: String
}

public struct AiSuggestion: Codable, Hashable, Sendable {
    public let title: String
    public let year: Int?
    /// The movie or series here, if it is.
    public let id: Int?
}

public struct AiSearch: Codable, Sendable {
    /// The suggestions in the library, best fit first.
    public let results: [ListItem]
    /// Every suggestion, here or not.
    public let suggested: [AiSuggestion]
    /// This search's id, with the server's search memory on and something
    /// found, for saying which result was opened (Melete 0.15).
    public let search: Int?
}

/// A title from TMDB, marked by where it stands here.
/// Which of a search's results was opened: its movie or series id.
public struct OpenedResult: Codable, Sendable {
    public let id: Int

    public init(id: Int) {
        self.id = id
    }
}

public struct DiscoverItem: Codable, Hashable, Sendable, Identifiable {

    public enum State: String, Codable, Sendable {
        case playable
        case requested
        case requestable
    }

    /// `tmdb:movie:603`, `tmdb:tv:1399`.
    public let id: String
    public let kind: TitleKind
    public let tmdbId: Int
    public let title: String
    public let year: Int?
    public let overview: String?
    public let poster: String?
    public let state: State
    /// The title's id here, when it is playable.
    public let libraryId: Int?
    /// The viewer's own open request for it.
    public let requestId: Int?
}

public struct NewRequest: Codable, Sendable {
    /// `movie` or `series`.
    public let kind: String
    public let tmdbId: Int
    /// One season of a series; nil for all of it.
    public let season: Int?

    public init(kind: TitleKind, tmdbId: Int, season: Int? = nil) {
        self.kind = kind.rawValue
        self.tmdbId = tmdbId
        self.season = season
    }
}

/// How an approved request is getting on.
public struct WantedProgress: Codable, Hashable, Sendable {
    /// `wanted`, `searching`, `downloading`, `transferring`, `importing`,
    /// `in_library` or `failed`.
    public let step: String
    /// How much is downloaded, while downloading.
    public let percent: Double?
    /// The latest word on it, in plain words.
    public let message: String?
    /// While it is being copied home: how far that has got. Nil otherwise,
    /// and from a server older than the field.
    public let copied: Copying?
    /// Where it is coming from: `torrent` or `soulseek`.
    public let source: String?
    /// Its latest download died: no one was sharing it and nothing else
    /// could be grabbed. The step stays `searching` for a title still looked
    /// for, so this is the only sign. Nil from a server older than the field.
    public let dead: Bool?
    /// When the download last changed, in Unix seconds; nil for a step
    /// worked out from the library.
    public let updatedAt: Int?

    public struct Copying: Codable, Hashable, Sendable {
        public let bytes: Int
        public let total: Int
        public let bytesPerSecond: Int?
        public let secondsLeft: Int?
    }
}

public struct MediaRequest: Codable, Hashable, Sendable, Identifiable {
    public let id: Int
    /// `movie`, `series`, `artist`, `album` or `song`.
    public let kind: String
    public let tmdbId: Int?
    public let season: Int?
    public let title: String
    public let year: Int?
    public let poster: String?
    /// `requested`, `approved` or `declined`.
    public let state: String
    /// Why it was declined.
    public let reason: String?
    public let createdAt: Int
    public let progress: WantedProgress?
    /// Who asked.
    public let username: String?
    /// For music: the artist.
    public let artist: String?
    /// When it was approved or declined, in Unix seconds.
    public let decidedAt: Int?
    /// Who decided; nil when it was approved as it was made.
    public let decidedBy: String?
    /// For an approved series: each of its seasons and how it is getting on.
    public let seasons: [RequestSeason]?
    /// What it became on the wanted list once approved; nil before, and
    /// once it's been taken off the list, when Melete no longer follows it.
    public let wantedId: Int?
    /// Why it still waits although its asker's requests are approved at
    /// once, in words (Melete 0.17).
    public let waitsBecause: String?
}

/// One of Melete's downloads, as far as cancelling a request needs it
/// (admins only).
public struct ServerDownload: Codable, Hashable, Sendable, Identifiable {
    public let id: Int
    /// `downloading`, `completed` (waiting on the download server to be
    /// copied home), `transferring`, `imported` or `failed`.
    public let state: String
    public let wantedMovieId: Int?
    public let wantedSeriesId: Int?

    /// Still on the download server, so removing it stops it: Melete
    /// refuses to remove one being copied home or already in the library.
    public var isRemovable: Bool {
        state == "downloading" || state == "completed"
    }
}

/// A season of an approved series request.
public struct RequestSeason: Codable, Hashable, Sendable {
    /// 0 is specials.
    public let season: Int
    /// What the order the series follows calls it, such as an arc's name; nil
    /// when that is only its number, and from a server older than the field.
    public let name: String?
    /// Whether it is looked for, whoever asked for it.
    public let monitored: Bool
    /// Episodes TMDB lists that have aired; nil when not known.
    public let episodes: Int?
    /// Episodes in the library.
    public let inLibrary: Int
    /// The same steps as a request's progress.
    public let step: String
    public let percent: Double?
    /// Not all of it is here, nothing is on its way, and a download for
    /// what's missing died. Nil from a server older than the field.
    public let dead: Bool?
}

/// The season a waiting series request asks for: one, or nil for all of it.
public struct RequestChange: Codable, Sendable {
    public let season: Int?

    public init(season: Int?) {
        self.season = season
    }

    /// Nil is sent as null: Melete needs the key either way.
    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(season, forKey: .season)
    }
}

public struct RequestPage: Codable, Sendable {
    public let total: Int
    public let items: [MediaRequest]
}

public extension MediaRequest {

    /// A film or a series: what Mneme plays. Melete also takes requests for
    /// music, which Mneme neither plays nor shows.
    var isVideo: Bool {
        kind == "movie" || kind == "series"
    }

    /// Approved, then taken off the wanted list: Melete no longer looks
    /// for it.
    var isCancelled: Bool {
        state == "approved" && wantedId == nil && isVideo
    }
}
