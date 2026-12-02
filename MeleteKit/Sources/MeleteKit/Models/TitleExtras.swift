//
// Mneme is free software: you can redistribute it and/or modify it under the
// terms of the GNU General Public License as published by the Free Software
// Foundation, either version 3 of the License, or (at your option) any later
// version. See LICENSE.md.
//
// Copyright (c) 2026 Mneme contributors
//

import Foundation

public struct CastMember: Codable, Hashable, Sendable {
    public let personId: Int
    public let name: String
    public let character: String?
    /// Artwork path (w185).
    public let profile: String?
}

public struct CrewMember: Codable, Hashable, Sendable {
    public let personId: Int
    public let name: String
    public let job: String
    public let profile: String?
}

public struct CollectionRef: Codable, Hashable, Sendable {
    public let id: Int
    public let name: String
    public let poster: String?
}

/// A collection a title is in: TMDB's, or one made in Melete (Melete 0.12).
public struct TitleCollection: Codable, Hashable, Sendable {
    /// TMDB's collection id, or with `made` Melete's own.
    public let id: Int
    public let made: Bool
    public let name: String

    public init(id: Int, made: Bool, name: String) {
        self.id = id
        self.made = made
        self.name = name
    }
}

public struct Credits: Codable, Hashable, Sendable {
    public let cast: [CastMember]
    public let crew: [CrewMember]
    /// TMDB's collection of a film; nil for a series or a film alone.
    public let collection: CollectionRef?
    /// Every collection the title is in: TMDB's collection of a film, then
    /// those an admin added it to, by name. Nil from a Melete before 0.12.
    public let collections: [TitleCollection]?

    /// Every collection the title is in, from a Melete before 0.12 too.
    public var allCollections: [TitleCollection] {
        collections ?? collection.map { [TitleCollection(id: $0.id, made: false, name: $0.name)] } ?? []
    }
}

/// A bonus video in a title's folder: a trailer, a featurette. Plays through
/// the file routes by its id; no progress is kept for it.
public struct Extra: Codable, Hashable, Sendable, Identifiable {
    public let id: Int
    /// `trailer`, `featurette`, `behind_the_scenes`, `deleted_scene`,
    /// `interview`, `scene`, `short`, `clip` or `other`.
    public let kind: String
    public let title: String
    public let durationSeconds: Double?
}

/// A collection's films, and since Melete 0.12 its series, in release
/// order (a series by its first air date).
public struct MovieCollection: Codable, Hashable, Sendable {
    public let id: Int
    /// Made in Melete rather than TMDB's; nil from a Melete before 0.12.
    public let made: Bool?
    public let name: String
    public let poster: String?
    public let backdrop: String?
    /// Whether TMDB was asked for the films not in the library; otherwise
    /// only those in it are listed.
    public let allFilms: Bool
    public let items: [DiscoverItem]
}

/// A collection on the Collections page (Melete 0.12).
public struct CollectionSummary: Codable, Hashable, Sendable, Identifiable {
    /// TMDB's collection id, or with `made` Melete's own.
    public let id: Int
    public let made: Bool
    public let name: String
    /// The collection's poster, else its earliest film's in the library.
    public let poster: String?
    /// How many of its films and series in the library the viewer may see.
    public let films: Int
    public let series: Int

    public var place: TitleCollection {
        TitleCollection(id: id, made: made, name: name)
    }
}

public struct Person: Codable, Hashable, Sendable {

    public struct Title: Codable, Hashable, Sendable {
        public let kind: TitleKind
        public let id: Int
        public let title: String
        public let year: Int?
        public let poster: String?
        public let characters: [String]
        public let jobs: [String]
    }

    public let id: Int
    public let name: String
    public let profile: String?
    /// Their titles in the library.
    public let titles: [Title]
}

/// Titles like one: the AI's picks when Melete has them on, else its own.
public struct SimilarTitles: Codable, Sendable {
    /// `ai`, or why these are Melete's own: `off`, `making`, `limited`,
    /// `busy`.
    public let status: String
    /// `ai` or `library`.
    public let source: String
    public let items: [AiPick]
}

/// A title chosen for the viewer: in the library, or to ask for.
public struct AiPick: Codable, Hashable, Sendable {
    public let kind: TitleKind
    /// The library's id; nil for a title to ask for.
    public let id: Int?
    public let tmdbId: Int?
    public let requestable: Bool
    public let title: String
    public let year: Int?
    public let poster: String?
    public let backdrop: String?
    /// Why, in a few words; text a model wrote, shown as plain text.
    public let reason: String?
}

public extension MeleteClient {

    func credits(_ kind: TitleKind, _ id: Int) async throws(MeleteError) -> Credits {
        try await send(Endpoint(.get, "api/v1/\(kind.pathComponent)/\(id)/credits"))
    }

    func similarTitles(_ kind: TitleKind, _ id: Int) async throws(MeleteError) -> SimilarTitles {
        try await send(Endpoint(.get, "api/v1/\(kind.pathComponent)/\(id)/similar"))
    }

    func extras(_ kind: TitleKind, _ id: Int) async throws(MeleteError) -> [Extra] {
        try await send(Endpoint(.get, "api/v1/\(kind.pathComponent)/\(id)/extras"))
    }

    /// TMDB's collection, or with `made` one made in Melete.
    func collection(_ id: Int, made: Bool = false) async throws(MeleteError) -> MovieCollection {
        try await send(Endpoint(.get, made ? "api/v1/collections/made/\(id)" : "api/v1/collections/\(id)"))
    }

    /// Every collection with a film or series the viewer may see, by name
    /// (Melete 0.12).
    func collections() async throws(MeleteError) -> [CollectionSummary] {
        try await send(Endpoint(.get, "api/v1/collections"))
    }

    func person(_ id: Int) async throws(MeleteError) -> Person {
        try await send(Endpoint(.get, "api/v1/people/\(id)"))
    }

    /// TMDB's recommendations for a title, by its TMDB id, each marked by
    /// where it stands here. Refused (409) unless discovery is on.
    func similar(_ kind: TitleKind, tmdbId: Int) async throws(MeleteError) -> [DiscoverItem] {
        let chart = kind == .movie ? "movie" : "tv"
        return try await send(Endpoint(.get, "api/v1/discover/similar/tmdb:\(chart):\(tmdbId)"))
    }
}
