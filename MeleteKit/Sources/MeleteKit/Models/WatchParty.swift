//
// Mneme is free software: you can redistribute it and/or modify it under the
// terms of the GNU General Public License as published by the Free Software
// Foundation, either version 3 of the License, or (at your option) any later
// version. See LICENSE.md.
//
// Copyright (c) 2026 Mneme contributors
//

import Foundation

/// A watch party: one film or episode played in step on every device in it.
/// Each device plays its own stream, with its own audio and subtitles.
public struct WatchParty: Codable, Hashable, Sendable, Identifiable {
    public let id: Int
    /// The six letters others join with.
    public let code: String
    /// Whoever started it, by username: they alone move it to another file.
    public let host: String
    public let fileId: Int
    public let movieId: Int?
    public let seriesId: Int?
    public let season: Int?
    public let episode: Int?
    /// Where the file was at `positionAt`, in milliseconds.
    public let positionMs: Int
    /// The server's time, in Unix milliseconds, that `positionMs` holds for.
    /// A moment ahead when a play was just set, so everyone starts together.
    public let positionAt: Int
    public let playing: Bool
    /// Raised by every change. A change sent against an older one is
    /// refused (409): another device got in first.
    public let version: Int
    /// What guests' streams are held to, in bits a second; nil for none.
    public let guestMaxBitrate: Int?
    /// Paused by Melete while someone loads, rather than by anyone's hand.
    public let held: Bool
    /// The names of those it is waiting for.
    public let waiting: [String]
    public let guests: [WatchPartyGuest]
    public let members: [WatchPartyMember]
    /// What the host said plays next, and when (Melete 0.12).
    public let upNext: PartyUpNext?
    /// The same waits as `waiting`, each with when it began and when the
    /// party plays on without them.
    public let waits: [PartyWait]?
    /// Who last played, paused, jumped or moved it on.
    public let lastChange: PartyLastChange?
    /// The lasting party this is a session of; nil for one started on its
    /// own.
    public let party: PartyRef?
    /// Its invite links, oldest first, never their secrets.
    public let links: [WatchPartyLink]?
}

/// The lasting party a session belongs to.
public struct PartyRef: Codable, Hashable, Sendable {
    public let id: Int
    public let name: String
    /// Whether the party passes over filler: its host's player offers the
    /// next episode that isn't filler. Nil from a Melete without it.
    public let skipFiller: Bool?
}

/// What plays next in a party, and when, on the server's clock. While the
/// party is paused the count holds.
public struct PartyUpNext: Codable, Hashable, Sendable {
    public let fileId: Int
    /// The film's name, or the series' with its season and episode.
    public let title: String
    /// Unix milliseconds on the server's clock.
    public let startsAt: Int
}

/// Someone the party is waiting for, until `endsAt` at most.
public struct PartyWait: Codable, Hashable, Sendable {
    public let name: String
    public let guest: Bool
    /// It waits for this device.
    public let you: Bool
    /// Unix milliseconds on the server's clock.
    public let since: Int
    /// When the party plays on without them, unless they're ready sooner.
    public let endsAt: Int
}

/// The last play, pause, jump or move to another file, and who made it.
public struct PartyLastChange: Codable, Hashable, Sendable {
    /// A username, or a guest's name.
    public let by: String
    public let guest: Bool
    /// This device made it.
    public let you: Bool
    /// `play`, `pause`, `seek` (a jump of 2 seconds or more) or `next`.
    public let kind: String
    /// Unix milliseconds on the server's clock.
    public let at: Int
}

/// An invite link of a party's, without its secret.
public struct WatchPartyLink: Codable, Hashable, Sendable, Identifiable {
    public let id: Int
    /// Who made it; nil once their account is gone.
    public let madeBy: String?
    /// How many people it lets in, and how many it has.
    public let admits: Int
    public let admitted: Int
    /// Unix milliseconds: it lets no one else in after.
    public let expiresAt: Int
    /// Not used up and not past its day.
    public let open: Bool
}

/// A party and the server's clock when it answered, for keeping in step.
public struct WatchPartyAnswer: Codable, Hashable, Sendable {
    public let party: WatchParty
    /// Unix milliseconds.
    public let serverTime: Int
}

/// An account in a party, on one of its devices.
public struct WatchPartyMember: Codable, Hashable, Sendable {
    public let username: String
    public let avatarUrl: String?
    public let device: String
    /// This device.
    public let you: Bool
}

/// A guest with no account, let in by an invite.
public struct WatchPartyGuest: Codable, Hashable, Sendable, Identifiable {
    public let id: Int
    public let name: String
    /// The link they came in through, in the party's `links`; nil once it
    /// was taken back.
    public let link: Int?
}

/// A link that lets one guest in once, within a day.
public struct WatchPartyInvite: Codable, Hashable, Sendable {
    public let invite: String
    /// The whole address, when Melete knows the one guests reach it at.
    public let link: String?
    /// The web page's path for it, to put after Melete's own address.
    public let path: String
    /// Unix milliseconds: unused by then, it lets no one in.
    public let expiresAt: Int
    /// How many people it lets in (Melete 0.12).
    public let people: Int?
}

/// How many people an invite lets in, once each: 1 to 5.
public struct WatchPartyInviteRequest: Codable, Sendable {
    public let people: Int

    public init(people: Int) {
        self.people = people
    }
}

/// What the host says plays next, and when; both nil to clear it.
public struct WatchPartyUpNextRequest: Codable, Sendable {
    public let fileId: Int?
    /// Unix milliseconds on the server's clock.
    public let startsAt: Int?

    public init(fileId: Int?, startsAt: Int?) {
        self.fileId = fileId
        self.startsAt = startsAt
    }

    // Both keys are required by the contract, null included, so they are
    // always written.
    enum CodingKeys: String, CodingKey {
        case fileId
        case startsAt
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(fileId, forKey: .fileId)
        try container.encode(startsAt, forKey: .startsAt)
    }
}

public struct WatchPartyStart: Codable, Sendable {
    public let fileId: Int
    public let positionMs: Int
    public let playing: Bool
    public let guestMaxBitrate: Int?

    public init(fileId: Int, positionMs: Int, playing: Bool, guestMaxBitrate: Int? = nil) {
        self.fileId = fileId
        self.positionMs = positionMs
        self.playing = playing
        self.guestMaxBitrate = guestMaxBitrate
    }
}

public struct WatchPartyJoin: Codable, Sendable {
    public let code: String

    public init(code: String) {
        self.code = code
    }
}

/// This device's play, pause or seek, or the host's move to another file,
/// against the version last seen.
public struct WatchPartyChange: Codable, Sendable {
    public let version: Int
    public let fileId: Int
    public let positionMs: Int
    public let playing: Bool

    public init(version: Int, fileId: Int, positionMs: Int, playing: Bool) {
        self.version = version
        self.fileId = fileId
        self.positionMs = positionMs
        self.playing = playing
    }
}

public struct WatchPartyWaiting: Codable, Sendable {
    public let waiting: Bool

    public init(waiting: Bool) {
        self.waiting = waiting
    }
}
