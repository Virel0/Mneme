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

/// What plays after an episode.
enum NextUp {

    /// Whose Skip filler decides whether filler is passed over.
    enum FillerRule {
        /// This account's own switch for the series.
        case own
        /// A watch party's: a lasting party's switch, or off for one
        /// started on its own. Members' own switches play no part.
        case party(skipsFiller: Bool)
    }

    /// The next episode on disk, or nil for a movie or the last episode.
    static func find(after target: PlayTarget, client: MeleteClient, filler: FillerRule = .own) async -> PlayTarget? {
        guard target.title.kind == .series, let seasonNumber = target.season, let episodeNumber = target.episode else {
            return nil
        }

        let seriesID = target.title.id
        guard let series = try? await client.series(seriesID),
              var season = try? await client.season(seasonNumber, ofSeries: seriesID)
        else { return nil }

        // Only a series with filler data has the switch; a Melete without
        // it answers not found, which is off.
        let skipsFiller = switch filler {
        case let .party(partySkips): partySkips
        case .own where series.fillerSource != nil: await (try? client.skipFiller(series: seriesID))?.skipFiller ?? false
        case .own: false
        }

        // Past a season that is all filler, when skipping it, to the next.
        var after = episodeNumber
        var found: Episode?
        while found == nil {
            switch EpisodeOrder.next(after: after, in: season, seasons: series.seasons, skippingFiller: skipsFiller) {
            case let .inSeason(episode):
                found = episode
            case let .firstOf(number):
                guard let following = try? await client.season(number, ofSeries: seriesID) else { return nil }
                season = following
                found = EpisodeOrder.first(in: following, skippingFiller: skipsFiller)
                after = following.episodes.map(\.episode).max() ?? 0
            case .none:
                return nil
            }
        }
        let seasonOfNext = season.season

        guard let episode = found, let file = episode.files.first else { return nil }
        return PlayTarget(
            fileID: file.id,
            label: [Format.episodeCode(season: seasonOfNext, episode: episode.episode), episode.name]
                .compactMap(\.self)
                .joined(separator: " · "),
            title: target.title,
            season: seasonOfNext,
            episode: episode.episode,
            restarts: false
        )
    }
}
