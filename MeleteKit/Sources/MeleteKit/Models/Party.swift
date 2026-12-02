//
// Mneme is free software: you can redistribute it and/or modify it under the
// terms of the GNU General Public License as published by the Free Software
// Foundation, either version 3 of the License, or (at your option) any later
// version. See LICENSE.md.
//
// Copyright (c) 2026 Mneme contributors
//

import Foundation

/// A lasting watch party (Melete 0.12): a name that keeps what its members
/// watched together, opened as a session (a `WatchParty`) to watch again.
public struct Party: Codable, Hashable, Sendable, Identifiable {
    public let id: Int
    public let name: String
    /// Who made it, by username: they rename, reopen and delete it.
    public let owner: String
    public let youMadeIt: Bool
    /// Unix milliseconds.
    public let createdAt: Int
    public let updatedAt: Int
    /// When it last watched anything together, in Unix seconds.
    public let lastWatchedAt: Int?
    /// Who made it first, then whoever has been in it.
    public let people: [PartyPerson]
    /// Where it picks up: the first of its up next.
    public let place: PartyEntry?
    /// Its open session, if any.
    public let session: PartySession?
    /// Whether its up next passes over filler, set by whoever made it; nil
    /// from a Melete without it.
    public let skipFiller: Bool?
}

/// A lasting party with what it would watch next and what it watched.
public struct PartyDetail: Codable, Hashable, Sendable, Identifiable {
    public let id: Int
    public let name: String
    public let owner: String
    public let youMadeIt: Bool
    public let createdAt: Int
    public let updatedAt: Int
    public let lastWatchedAt: Int?
    public let people: [PartyPerson]
    public let place: PartyEntry?
    public let session: PartySession?
    public let skipFiller: Bool?
    /// Up to 10, most recent first.
    public let upNext: [PartyEntry]
    /// Up to 100, most recent first.
    public let history: [PartyEntry]
}

public struct PartyPerson: Codable, Hashable, Sendable {
    public let username: String
    public let avatarUrl: String?
}

/// A lasting party's open session: the watch party's id and code, what it
/// plays, and how many devices are in it.
public struct PartySession: Codable, Hashable, Sendable {
    public let id: Int
    public let code: String
    public let fileId: Int
    public let devices: Int
}

/// A film or episode in a lasting party's up next or history.
public struct PartyEntry: Codable, Hashable, Sendable {
    /// `resume` for one partway through, `next` for the episode after one
    /// finished; in history, `watched` or `started`.
    public let kind: String
    public let fileId: Int
    /// How far in the party got; 0 once watched or not started.
    public let positionSeconds: Double
    public let durationSeconds: Double?
    /// When the party last watched it, in Unix seconds.
    public let at: Int
    public let movieId: Int?
    public let seriesId: Int?
    public let season: Int?
    public let episode: Int?
    /// The film's or the series' title.
    public let title: String
    public let year: Int?
    public let episodeName: String?
    public let poster: String?
    public let still: String?
    public let backdrop: String?
}

/// A lasting party's name: 1 to 60 characters.
public struct PartyName: Codable, Sendable {
    public let name: String

    public init(name: String) {
        self.name = name
    }
}

/// Opening a lasting party's session: where its history picks up, unless a
/// file is given.
public struct PartyOpen: Codable, Sendable {
    public let fileId: Int?
    public let positionMs: Int
    public let guestMaxBitrate: Int?

    public init(fileId: Int? = nil, positionMs: Int = 0, guestMaxBitrate: Int? = nil) {
        self.fileId = fileId
        self.positionMs = positionMs
        self.guestMaxBitrate = guestMaxBitrate
    }
}
