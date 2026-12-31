//
// Mneme is free software: you can redistribute it and/or modify it under the
// terms of the GNU General Public License as published by the Free Software
// Foundation, either version 3 of the License, or (at your option) any later
// version. See LICENSE.md.
//
// Copyright (c) 2026 Mneme contributors
//

import Foundation
@testable import MeleteKit
import Testing

/// Holds the models to Melete's API contract, `src/api/openapi.json` in a
/// checkout of Melete beside this repository, or wherever `MELETE_OPENAPI`
/// points.
///
/// For each model, a JSON value with every property of its schema filled in
/// (none of them null) is built from the schema and decoded: a model field the
/// schema does not have, or has with another type, fails the decode. The
/// value is then encoded again and must come back with exactly the sample's
/// keys, at every level. A misspelt optional field decodes to nil without
/// complaint; it shows here as a key that went missing. A field a model leaves
/// out on purpose is listed in `skipped`.
struct ContractTests {

    nonisolated(unsafe) static let spec: [String: Any] = {
        let url = if let path = ProcessInfo.processInfo.environment["MELETE_OPENAPI"] {
            URL(filePath: path)
        } else {
            // This file is <repo>/MeleteKit/Tests/MeleteKitTests/; Melete is
            // a sibling of <repo>.
            URL(filePath: #filePath)
                .deletingLastPathComponent()
                .deletingLastPathComponent()
                .deletingLastPathComponent()
                .deletingLastPathComponent()
                .deletingLastPathComponent()
                .appending(path: "Melete/src/api/openapi.json")
        }
        // swiftlint:disable:next force_try force_cast
        return try! JSONSerialization.jsonObject(with: Data(contentsOf: url)) as! [String: Any]
    }()

    static var schemas: [String: Any] {
        // swiftlint:disable:next force_cast
        (spec["components"] as! [String: Any])["schemas"] as! [String: Any]
    }

    /// Schema name, model, and the schema's fields the model leaves out on
    /// purpose, as paths below the model ("episode.still").
    nonisolated(unsafe) static let models: [(String, any Codable.Type, Set<String>)] = [
        ("Health", Health.self, []),
        ("User", User.self, []),
        ("LoginRequest", LoginRequest.self, []),
        ("LoginResponse", LoginResponse.self, []),
        ("SecondFactorNeeded", SecondFactorNeeded.self, []),
        ("SecondFactorRequest", SecondFactorRequest.self, []),
        ("QuickConnectRequest", QuickConnectRequest.self, []),
        ("QuickConnectNamedRequest", QuickConnectRequest.self, []),
        ("QuickConnectDevice", WaitingDevice.self, []),
        ("QuickConnectCode", QuickConnectCode.self, []),
        ("QuickConnectPoll", QuickConnectPoll.self, []),
        ("AvatarGallery", AvatarGallery.self, []),
        ("AvatarCategory", AvatarCategory.self, []),
        ("AvatarPictures", AvatarPictures.self, []),
        ("AvatarSet", AvatarSet.self, []),
        ("OfflineCopy", OfflineCopy.self, []),
        ("WatchHome", WatchHome.self, []),
        ("WatchHomeRow", WatchHomeRow.self, []),
        ("WatchHomeItem", WatchHomeItem.self, []),
        ("WatchHomeHeroItem", WatchHomeItem.self, []),
        ("File", MediaFile.self, []),
        ("MovieDetail", MovieDetail.self, []),
        // Seasons and episodes come already numbered in the order it follows.
        ("SeriesDetail", SeriesDetail.self, ["episode_order"]),
        ("SeasonSummary", SeasonSummary.self, []),
        ("Season", Season.self, []),
        ("Episode", Episode.self, []),
        ("TitleArtwork", TitleArtwork.self, []),
        ("ListItem", ListItem.self, []),
        ("Page", Page<ListItem>.self, []),
        ("Genre", Genre.self, []),
        ("ProgressEntry", ProgressEntry.self, []),
        ("Progress", Progress.self, []),
        ("WatchedRequest", WatchedRequest.self, []),
        ("SeriesWatched", SeriesWatched.self, []),
        ("Favourite", Favourite.self, []),
        ("FavouriteList", FavouriteList.self, []),
        ("FavouriteState", FavouriteState.self, []),
        ("FileSegments", FileSegments.self, []),
        ("TrackPick", TrackPick.self, []),
        ("RecapPreference", RecapPreference.self, []),
        ("WatchParty", WatchParty.self, []),
        ("WatchPartyAnswer", WatchPartyAnswer.self, []),
        ("ListenMember", WatchPartyMember.self, []),
        ("WatchPartyGuest", WatchPartyGuest.self, []),
        ("WatchPartyInvite", WatchPartyInvite.self, []),
        ("WatchPartyStartInput", WatchPartyStart.self, []),
        ("ListenJoinInput", WatchPartyJoin.self, []),
        ("WatchPartyChangeInput", WatchPartyChange.self, []),
        ("WaitingInput", WatchPartyWaiting.self, []),
        ("WatchPartyInviteInput", WatchPartyInviteRequest.self, []),
        ("UpNextInput", WatchPartyUpNextRequest.self, []),
        ("WatchPartyLink", WatchPartyLink.self, []),
        ("PartyUpNext", PartyUpNext.self, []),
        ("PartyWait", PartyWait.self, []),
        ("PartyLastChange", PartyLastChange.self, []),
        ("Party", Party.self, []),
        ("PartyDetail", PartyDetail.self, []),
        ("PartyEntry", PartyEntry.self, []),
        ("PartyNameInput", PartyName.self, []),
        ("PartyOpenInput", PartyOpen.self, []),
        ("SkipFillerState", SkipFillerState.self, []),
        ("FillerSource", FillerSource.self, []),
        // The tunnel's address comes with the device when it's added.
        ("TunnelDevices", TunnelDevices.self, ["server"]),
        ("TunnelDevice", TunnelDevice.self, []),
        ("NewTunnelDevice", NewTunnelDevice.self, []),
        // For scanning from the WireGuard app; this app sets the tunnel up
        // itself.
        ("TunnelDeviceAdded", TunnelDeviceAdded.self, ["wireguard_config_qr"]),
        ("PlayResponse", PlayResponse.self, []),
        ("ProgressReport", ProgressReport.self, []),
        ("SubtitleTrack", SubtitleTrack.self, []),
        ("MachineSubtitleTrack", SubtitleTrack.self, []),
        ("FetchedStyledSubtitleTrack", SubtitleTrack.self, []),
        ("AttachedFont", AttachedFont.self, []),
        ("TrackChoice", TrackChoice.self, []),
        ("Trickplay", Trickplay.self, []),
        ("DiagnosticsKept", DiagnosticsKept.self, []),
        // Music isn't played here.
        (
            "AiAbout",
            AiAbout.self,
            [
                "sound_search", "features.music_search", "features.mixes", "features.picks", "features.sound_search",
                "features.subtitle_translation", "features.speech_subtitles", "features.search.device",
            ]
        ),
        ("AiFeatureState", AiFeatureState.self, ["device"]),
        ("AiSearchRequest", AiSearchRequest.self, []),
        ("AiSuggestion", AiSuggestion.self, []),
        ("AiSearch", AiSearch.self, []),
        ("DiscoverItem", DiscoverItem.self, []),
        (
            "NewRequest",
            NewRequest.self,
            [
                "mb_artist_id", "mb_release_group_id", "mb_recording_id", "title", "artist", "library_id",
                "profile_id", "music_profile_id", "monitored", "search_now", "seasons", "deezer_id",
            ]
        ),
        ("CastMember", CastMember.self, []),
        ("CrewMember", CrewMember.self, []),
        ("Credits", Credits.self, []),
        ("Extra", Extra.self, []),
        ("Collection", MovieCollection.self, []),
        ("CollectionSummary", CollectionSummary.self, []),
        ("Person", Person.self, []),
        ("VideoStream", VideoStream.self, ["dolby_vision", "interlaced"]),
        ("AudioStream", AudioStream.self, []),
        ("MediaInfo", MediaInfo.self, ["subtitles", "video[].dolby_vision", "video[].interlaced"]),
        (
            "FileInfo",
            FileInfo.self,
            [
                "modified_at", "trickplay", "subtitle_search", "offline", "media.subtitles",
                "media.video[].dolby_vision", "media.video[].interlaced",
            ]
        ),
        (
            "TranscodeRequest",
            TranscodeRequest.self,
            ["audio_mode", "avc_fmp4", "dolby_vision_fallback", "dolby_vision_profile_7"]
        ),
        ("TranscodeResponse", TranscodeResponse.self, []),
        ("Languages", Languages.self, []),
        ("KindLanguages", KindLanguages.self, []),
        ("PlaybackPreferences", PlaybackSettings.self, []),
        ("SimilarTitles", SimilarTitles.self, []),
        ("AiPick", AiPick.self, []),
        ("QuickConnectApproveRequest", QuickConnectApproveRequest.self, []),
        ("QuickConnectLookup", QuickConnectLookup.self, []),
        ("QuickConnectApproved", QuickConnectApproved.self, []),
        ("WantedProgress", WantedProgress.self, ["kind", "wanted_id", "title", "download_id"]),
        ("RequestSeason", RequestSeason.self, []),
        (
            "Download",
            ServerDownload.self,
            [
                "source", "infohash", "title", "wanted_album_id", "wanted_song_id", "season", "episode",
                "progress", "size", "message", "added_at", "completed_at", "destination", "replaces",
                "import_position", "copied", "superseded_by", "held", "placed",
                "wanted_book_id", "wanted_comic_id", "preview", "audio_cue",
            ]
        ),
        ("RequestChange", RequestChange.self, []),
        ("BriefTitle", BriefTitle.self, []),
        ("ReplayTitle", ReplayTitle.self, []),
        // Music's cards aren't in the watching story.
        ("YearReplay", YearReplay.self, ["music", "listening_age"]),
        // The hours of the week aren't drawn.
        ("WatchStats", WatchStats.self, ["week"]),
        ("RankingList", RankingList.self, []),
        ("UnrankedList", UnrankedList.self, []),
        ("RankingStep", RankingStep.self, []),
        (
            "Request",
            MediaRequest.self,
            [
                "user_id", "service", "mb_artist_id", "mb_release_group_id", "mb_recording_id",
                "search_started",
                "progress.kind", "progress.wanted_id", "progress.title", "progress.download_id",
            ]
        ),
    ]

    @Test(arguments: models.map(\.0))
    func `model matches schema`(_ name: String) throws {
        let (_, type, skipped) = try #require(Self.models.first { $0.0 == name })
        let schema = try #require(Self.schemas[name] as? [String: Any], "\(name) is not in openapi.json")

        let sample = Self.sample(schema)
        let decoded = try JSONDecoder.melete.decode(type, from: JSONSerialization.data(withJSONObject: sample))
        let encoded = try JSONSerialization.jsonObject(with: JSONEncoder.melete.encode(decoded))

        Self.expectSameKeys(encoded, sample, skipped: skipped, at: "")
    }

    /// Answers whose schema is written out in the operation rather than
    /// named: method and path, status, and the model.
    nonisolated(unsafe) static let answers: [(String, String, String, any Codable.Type)] = [
        ("get", "/api/v1/files/{id}/offline", "200", OfflineChoices.self),
        ("post", "/api/v1/offline/{id}/link", "200", OfflineLink.self),
    ]

    static func operation(_ method: String, _ path: String) -> [String: Any]? {
        let paths = spec["paths"] as? [String: Any]
        return (paths?[path] as? [String: Any])?[method] as? [String: Any]
    }

    @Test(arguments: answers.map { "\($0.0) \($0.1)" })
    func `answer matches schema`(_ name: String) throws {
        let (method, path, status, type) = try #require(Self.answers.first { "\($0.0) \($0.1)" == name })
        let operation = try #require(Self.operation(method, path), "\(name) is not in openapi.json")
        let responses = try #require(operation["responses"] as? [String: Any])
        let response = try #require(responses[status] as? [String: Any])
        let content = try #require((response["content"] as? [String: Any])?["application/json"] as? [String: Any])
        let schema = try #require(content["schema"] as? [String: Any])

        let sample = Self.sample(schema)
        let decoded = try JSONDecoder.melete.decode(type, from: JSONSerialization.data(withJSONObject: sample))
        let encoded = try JSONSerialization.jsonObject(with: JSONEncoder.melete.encode(decoded))

        Self.expectSameKeys(encoded, sample, skipped: [], at: "")
    }

    /// Every field an offline copy is asked for with is one the server reads:
    /// a transcode's choice, or the subtitles to keep.
    @Test
    func `offline request fields are in the schema`() throws {
        let operation = try #require(Self.operation("post", "/api/v1/files/{id}/offline"))
        let body = try #require(operation["requestBody"] as? [String: Any])
        let content = try #require((body["content"] as? [String: Any])?["application/json"] as? [String: Any])
        let schema = try #require(content["schema"] as? [String: Any])
        var known = Set((schema["properties"] as? [String: Any] ?? [:]).keys)
        for part in schema["allOf"] as? [[String: Any]] ?? [] {
            known.formUnion((Self.resolve(part)["properties"] as? [String: Any] ?? [:]).keys)
        }

        let request = OfflineRequest(maxHeight: 720, videoCodec: "hevc", audioStream: 1, audioChannels: 8, subtitles: ["s3"])
        let sent = try #require(JSONSerialization.jsonObject(with: JSONEncoder.melete.encode(request)) as? [String: Any])
        #expect(Set(sent.keys).subtracting(known).isEmpty, "not in the schema: \(Set(sent.keys).subtracting(known))")
        #expect(Set(sent.keys) == ["max_height", "video_codec", "audio_stream", "audio_channels", "subtitles"])
    }

    // MARK: - Sample values

    static func resolve(_ schema: [String: Any]) -> [String: Any] {
        if let ref = schema["$ref"] as? String, let name = ref.split(separator: "/").last {
            return resolve(schemas[String(name)] as? [String: Any] ?? [:])
        }
        for key in ["anyOf", "oneOf"] {
            if let options = schema[key] as? [[String: Any]] {
                // The first option that is not null.
                let option = options.first { ($0["type"] as? String) != "null" } ?? [:]
                return resolve(option)
            }
        }
        return schema
    }

    static func type(of schema: [String: Any]) -> String? {
        if let type = schema["type"] as? String {
            return type
        }
        return (schema["type"] as? [String])?.first { $0 != "null" }
    }

    static func sample(_ schema: [String: Any]) -> Any {
        let schema = resolve(schema)

        if let values = schema["enum"] as? [Any], let first = values.first(where: { !($0 is NSNull) }) {
            return first
        }

        switch type(of: schema) {
        case "object":
            let properties = schema["properties"] as? [String: [String: Any]] ?? [:]
            return properties.mapValues { sample($0) }
        case "array":
            return [sample(schema["items"] as? [String: Any] ?? [:])]
        case "integer": return 1
        case "number": return 0.5
        case "boolean": return true
        default: return "text"
        }
    }

    static func expectSameKeys(_ encoded: Any, _ sample: Any, skipped: Set<String>, at path: String) {
        if let sample = sample as? [String: Any] {
            let encoded = encoded as? [String: Any] ?? [:]
            for (key, value) in sample {
                let keyPath = path.isEmpty ? key : "\(path).\(key)"
                guard !skipped.contains(keyPath) else { continue }
                guard let encodedValue = encoded[key] else {
                    Issue.record("\(keyPath) is in the schema but did not survive decoding: misnamed, or missing from the model")
                    continue
                }
                expectSameKeys(encodedValue, value, skipped: skipped, at: keyPath)
            }
            for key in encoded.keys where sample[key] == nil {
                Issue.record("\(path.isEmpty ? key : "\(path).\(key)") is in the model but not in the schema")
            }
        } else if let sample = sample as? [Any], let first = sample.first {
            for element in encoded as? [Any] ?? [] {
                expectSameKeys(element, first, skipped: skipped, at: "\(path)[]")
            }
        }
    }
}
