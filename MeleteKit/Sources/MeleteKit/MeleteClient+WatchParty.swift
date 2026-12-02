//
// Mneme is free software: you can redistribute it and/or modify it under the
// terms of the GNU General Public License as published by the Free Software
// Foundation, either version 3 of the License, or (at your option) any later
// version. See LICENSE.md.
//
// Copyright (c) 2026 Mneme contributors
//

import Foundation

/// Watch parties, for this device: membership belongs to its sign-in. The
/// event stream's `watch_party` says when any of them changes.
public extension MeleteClient {

    /// The parties this device is in.
    func watchParties() async throws(MeleteError) -> [WatchParty] {
        try await send(Endpoint(.get, "api/v1/watch-parties"))
    }

    /// Starts a party playing the file, with this device as its host.
    func startWatchParty(_ start: WatchPartyStart) async throws(MeleteError) -> WatchPartyAnswer {
        try await send(Endpoint(.post, "api/v1/watch-parties", json: start))
    }

    /// Joins by the party's code. Refused (403) when this account may not
    /// watch what it plays; five wrong codes lock joining for a while (429).
    func joinWatchParty(code: String) async throws(MeleteError) -> WatchPartyAnswer {
        try await send(Endpoint(.post, "api/v1/watch-parties/join", json: WatchPartyJoin(code: code)))
    }

    func watchParty(_ id: Int) async throws(MeleteError) -> WatchPartyAnswer {
        try await send(Endpoint(.get, "api/v1/watch-parties/\(id)"))
    }

    /// Refused (409) when another change got in first: fetch it and follow.
    func changeWatchParty(_ id: Int, _ change: WatchPartyChange) async throws(MeleteError) -> WatchPartyAnswer {
        try await send(Endpoint(.put, "api/v1/watch-parties/\(id)", json: change))
    }

    /// Says this device is loading or buffering, or ready again. A playing
    /// party pauses for it, for 30 seconds at most.
    func setWatchPartyWaiting(_ id: Int, _ waiting: Bool) async throws(MeleteError) -> WatchPartyAnswer {
        try await send(Endpoint(.put, "api/v1/watch-parties/\(id)/waiting", json: WatchPartyWaiting(waiting: waiting)))
    }

    func leaveWatchParty(_ id: Int) async throws(MeleteError) {
        _ = try await send(Endpoint<NoContent>(.post, "api/v1/watch-parties/\(id)/leave"))
    }

    /// Ends it for everyone: its host's, or an admin's.
    func endWatchParty(_ id: Int) async throws(MeleteError) {
        _ = try await send(Endpoint<NoContent>(.delete, "api/v1/watch-parties/\(id)"))
    }

    /// A link that lets guests with no account in, each once, within a
    /// day: 1 to 5 people.
    func inviteWatchPartyGuest(_ id: Int, people: Int = 1) async throws(MeleteError) -> WatchPartyInvite {
        try await send(Endpoint(.post, "api/v1/watch-parties/\(id)/invites", json: WatchPartyInviteRequest(people: people)))
    }

    /// The host says what plays next and when, so every device counts down
    /// to it; nil and nil clear it.
    func setWatchPartyUpNext(_ id: Int, fileId: Int?, startsAt: Int?) async throws(MeleteError) -> WatchPartyAnswer {
        try await send(Endpoint(
            .put,
            "api/v1/watch-parties/\(id)/up-next",
            json: WatchPartyUpNextRequest(fileId: fileId, startsAt: startsAt)
        ))
    }

    func sendWatchPartyGuestAway(_ id: Int, guest: Int) async throws(MeleteError) {
        _ = try await send(Endpoint<NoContent>(.delete, "api/v1/watch-parties/\(id)/guests/\(guest)"))
    }

    // MARK: - Lasting parties (Melete 0.12)

    /// The lasting parties this account is in.
    func parties() async throws(MeleteError) -> [Party] {
        try await send(Endpoint(.get, "api/v1/parties"))
    }

    func party(_ id: Int) async throws(MeleteError) -> PartyDetail {
        try await send(Endpoint(.get, "api/v1/parties/\(id)"))
    }

    func makeParty(named name: String) async throws(MeleteError) -> PartyDetail {
        try await send(Endpoint(.post, "api/v1/parties", json: PartyName(name: name)))
    }

    /// Its owner's alone.
    func renameParty(_ id: Int, to name: String) async throws(MeleteError) -> PartyDetail {
        try await send(Endpoint(.patch, "api/v1/parties/\(id)", json: PartyName(name: name)))
    }

    /// Its owner's alone. While it's on, the party's up next, and the next
    /// episode its host's player offers, pass over filler.
    func setPartySkipFiller(_ id: Int, _ skipFiller: Bool) async throws(MeleteError) -> PartyDetail {
        try await send(Endpoint(.put, "api/v1/parties/\(id)/skip-filler", json: SkipFillerState(skipFiller: skipFiller)))
    }

    /// Its owner's alone.
    func deleteParty(_ id: Int) async throws(MeleteError) {
        _ = try await send(Endpoint<NoContent>(.delete, "api/v1/parties/\(id)"))
    }

    /// Opens a session where the party's history picks up, or at the file
    /// given, with this device as its host.
    func openParty(_ id: Int, _ open: PartyOpen = PartyOpen()) async throws(MeleteError) -> WatchPartyAnswer {
        try await send(Endpoint(.post, "api/v1/parties/\(id)/session", json: open))
    }

    /// Joins its open session.
    func joinParty(_ id: Int) async throws(MeleteError) -> WatchPartyAnswer {
        try await send(Endpoint(.post, "api/v1/parties/\(id)/session/join"))
    }

    /// Ends its open session for everyone.
    func closeParty(_ id: Int) async throws(MeleteError) {
        _ = try await send(Endpoint<NoContent>(.delete, "api/v1/parties/\(id)/session"))
    }
}
