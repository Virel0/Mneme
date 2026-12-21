//
// Mneme is free software: you can redistribute it and/or modify it under the
// terms of the GNU General Public License as published by the Free Software
// Foundation, either version 3 of the License, or (at your option) any later
// version. See LICENSE.md.
//
// Copyright (c) 2026 Mneme contributors
//

import Foundation

public extension MeleteClient {

    /// A stream link for a file, where to resume, its skippable parts and
    /// the tracks chosen for this viewer. Said what it's played as, Melete
    /// 0.16 refuses a file that isn't one of that title's or episode's (409),
    /// as when it has since been counted as another episode; an older
    /// Melete doesn't check.
    func play(file id: Int, as playedAs: PlayedAs? = nil) async throws(MeleteError) -> PlayResponse {
        try await send(Endpoint(.post, "api/v1/files/\(id)/play", query: playedAs?.query ?? []))
    }

    /// Sent every few seconds while playing and when stopping. Reaching 90%
    /// marks the file watched.
    func reportProgress(file id: Int, _ report: ProgressReport) async throws(MeleteError) -> Progress {
        try await send(Endpoint(.put, "api/v1/files/\(id)/progress", json: report))
    }

    func subtitles(file id: Int) async throws(MeleteError) -> [SubtitleTrack] {
        try await send(Endpoint(.get, "api/v1/files/\(id)/subtitles"))
    }

    /// The viewer's playback choices.
    func playbackSettings() async throws(MeleteError) -> PlaybackSettings {
        try await send(Endpoint(.get, "api/v1/me/playback"))
    }

    func setPlaybackSettings(_ change: PlaybackSettingsChange) async throws(MeleteError) -> PlaybackSettings {
        try await send(Endpoint(.put, "api/v1/me/playback", json: change))
    }

    /// What's done about the viewer's recaps (Melete 0.13).
    func recaps() async throws(MeleteError) -> RecapPreference {
        try await send(Endpoint(.get, "api/v1/me/playback/recaps"))
    }

    func setRecaps(_ recaps: RecapPreference.Recaps) async throws(MeleteError) -> RecapPreference {
        try await send(Endpoint(.put, "api/v1/me/playback/recaps", json: RecapPreference(recaps: recaps)))
    }

    func trickplay(file id: Int) async throws(MeleteError) -> Trickplay {
        try await send(Endpoint(.get, "api/v1/files/\(id)/trickplay"))
    }

    /// The viewer changed tracks by hand in an episode; the series' next
    /// episodes play with tracks like these.
    func setTrackChoice(file id: Int, _ choice: TrackChoice) async throws(MeleteError) {
        _ = try await send(Endpoint<NoContent>(.put, "api/v1/files/\(id)/track-choice", json: choice))
    }

    /// The file's intro or credits played through to its end: it is no
    /// longer new to this viewer, in this or any episode it is in.
    func segmentSeen(file id: Int, _ kind: SeenSegment) async throws(MeleteError) {
        _ = try await send(Endpoint<NoContent>(.put, "api/v1/files/\(id)/segments/seen", json: SeenSegmentBody(kind: kind)))
    }

    func sendDiagnostics(_ report: DiagnosticsReport) async throws(MeleteError) -> DiagnosticsKept {
        try await send(Endpoint(.post, "api/v1/me/diagnostics", json: report))
    }

    /// A text subtitle track of the stream link's file, as WebVTT. Loads
    /// without headers: the link carries its own token.
    func subtitleURL(stream streamURL: URL, track: String) -> URL {
        streamURL.appending(path: "subtitles/\(track).vtt")
    }

    /// An ASS/SSA track of the stream link's file as it is, styling and all,
    /// and the encoding its Content-Type names: an embedded track comes in
    /// UTF-8, a file beside the video byte for byte.
    func assScript(stream streamURL: URL, track: SubtitleTrack) async throws(MeleteError) -> String {
        guard let path = track.assUrl else { throw .transport("\(track.track) isn't an ASS track.") }
        let (data, response) = try await fetch(streamURL.appending(path: path))
        let encoding = response.textEncodingName
            .map { CFStringConvertIANACharSetNameToEncoding($0 as CFString) }
            .flatMap { $0 == kCFStringEncodingInvalidId ? nil : String.Encoding(rawValue: CFStringConvertEncodingToNSStringEncoding($0)) }
        guard let script = String(data: data, encoding: encoding ?? .utf8) ?? String(data: data, encoding: .isoLatin1) else {
            throw .decoding("\(track.track)'s ASS file isn't text.")
        }
        return script
    }

    /// The fonts attached to the stream link's file, for drawing its ASS
    /// tracks as made.
    func attachedFonts(stream streamURL: URL) async throws(MeleteError) -> [AttachedFont] {
        let (data, _) = try await fetch(streamURL.appending(path: "fonts"))
        do {
            return try JSONDecoder.melete.decode([AttachedFont].self, from: data)
        } catch {
            throw .decoding(String(describing: error))
        }
    }

    /// One attached font's bytes.
    func fontData(_ font: AttachedFont) async throws(MeleteError) -> Data {
        guard let url = url(for: font.url) else { throw .transport("Not a valid address: \(font.url)") }
        return try await fetch(url).data
    }

    /// One sheet of seek-bar previews for the stream link's file.
    func trickplaySheetURL(stream streamURL: URL, sheet: Int) -> URL {
        streamURL.appending(path: "trickplay/\(sheet).jpg")
    }
}

/// The parts of a file that can be new to a viewer.
public enum SeenSegment: String, Encodable, Sendable {
    case intro
    case credits
}

private struct SeenSegmentBody: Encodable, Sendable {
    let kind: SeenSegment
}

/// What a file is played as: a movie, a series, or one of its episodes.
public enum PlayedAs: Hashable, Sendable {
    case movie(Int)
    case series(Int)
    /// The season and episode in the order the series follows.
    case episode(series: Int, season: Int, episode: Int)

    var query: [URLQueryItem] {
        switch self {
        case let .movie(id):
            [URLQueryItem(name: "movie", value: String(id))]
        case let .series(id):
            [URLQueryItem(name: "series", value: String(id))]
        case let .episode(series, season, episode):
            [
                URLQueryItem(name: "series", value: String(series)),
                URLQueryItem(name: "season", value: String(season)),
                URLQueryItem(name: "episode", value: String(episode)),
            ]
        }
    }
}
