//
// Mneme is free software: you can redistribute it and/or modify it under the
// terms of the GNU General Public License as published by the Free Software
// Foundation, either version 3 of the License, or (at your option) any later
// version. See LICENSE.md.
//
// Copyright (c) 2026 Mneme contributors
//

import Foundation

/// A part of a file that can be skipped, offered while it plays.
public struct SkipOffer: Hashable, Sendable {

    public enum Kind: String, Sendable {
        case recap
        case intro
        case preview
    }

    public let kind: Kind
    /// Where skipping lands.
    public let end: Double
    /// An intro this viewer hasn't played through: offered, but not skipped
    /// by itself.
    public var isNew = false
    /// A recap that runs straight into the intro is one skip, to the
    /// intro's end; this is where the intro starts, and `isNew` is the
    /// intro's.
    public var introStart: Double?

    public var title: String {
        switch kind {
        case .recap: introStart == nil ? "Skip Recap" : "Skip Recap and Intro"
        case .intro: "Skip Intro"
        case .preview: "Skip Preview"
        }
    }
}

/// What the player offers at a moment of a file, from its segments.
public struct SegmentGuide: Sendable {

    public let segments: FileSegments
    public let duration: Double?

    /// With no credits marked, the next episode is offered this long before
    /// the end, as Melete's web player does.
    public static let unmarkedCreditsLead: Double = 20

    /// A skip ending this close to where it would land is not worth a button.
    private static let minimumSkip: Double = 3

    public init(segments: FileSegments, duration: Double?) {
        self.segments = segments
        self.duration = duration
    }

    /// A recap ending this close before the intro's start runs straight
    /// into it, as Melete's web player has it.
    static let joinedSeconds: Double = 5

    /// The skip to offer at `time`, if any. Credits are not skipped: skipping
    /// them ends the episode, which is the next-episode offer's job. Recaps
    /// are offered as the viewer has them (none when `off`), and a recap
    /// running straight into the intro as one skip past both.
    public func skip(at time: Double, recaps: RecapPreference.Recaps = .manual) -> SkipOffer? {
        if recaps != .off, let recap = segments.recap, let offer = recapOffer(recap, at: time) {
            return offer
        }
        let candidates: [(SkipOffer.Kind, Segment?)] = [(.intro, segments.intro), (.preview, segments.preview)]
        for (kind, segment) in candidates {
            guard let segment, segment.startSeconds <= time, time < segment.endSeconds - Self.minimumSkip else { continue }
            return SkipOffer(kind: kind, end: segment.endSeconds, isNew: segment.isNew)
        }
        return nil
    }

    private func recapOffer(_ recap: Segment, at time: Double) -> SkipOffer? {
        if let intro = segments.intro {
            let gap = intro.startSeconds - recap.endSeconds
            if gap >= -1, gap <= Self.joinedSeconds {
                // Offered until the recap ends; the intro's own offer follows.
                guard recap.startSeconds <= time, time < recap.endSeconds else { return nil }
                return SkipOffer(kind: .recap, end: intro.endSeconds, isNew: intro.isNew, introStart: intro.startSeconds)
            }
        }
        guard recap.startSeconds <= time, time < recap.endSeconds - Self.minimumSkip else { return nil }
        return SkipOffer(kind: .recap, end: recap.endSeconds)
    }

    /// Where the player jumps by itself for `offer`, or nil to leave it to
    /// its button. Recaps follow the viewer's `recaps`, intros and previews
    /// `skipsIntros`. An intro new to the viewer plays the first time, so a
    /// recap and intro skipped together stop at the intro's start.
    public static func autoSkipEnd(
        for offer: SkipOffer,
        recaps: RecapPreference.Recaps,
        skipsIntros: Bool
    ) -> Double? {
        switch offer.kind {
        case .recap:
            guard recaps == .automatic else { return nil }
            guard let introStart = offer.introStart else { return offer.end }
            return skipsIntros && !offer.isNew ? offer.end : introStart
        case .intro, .preview:
            return skipsIntros && !offer.isNew ? offer.end : nil
        }
    }

    /// When the next episode is offered: the credits' start, else a little
    /// before the end. Nil when neither is known.
    public var nextUpStart: Double? {
        if let credits = segments.credits {
            return credits.startSeconds
        }
        return duration.map { max(0, $0 - Self.unmarkedCreditsLead) }
    }
}

/// Where the episode after this one is.
public enum NextEpisode: Equatable, Sendable {
    /// Later in the same season.
    case inSeason(Episode)
    /// The first episode on disk of another season, which has to be fetched.
    case firstOf(season: Int)
    /// This was the last.
    case none
}

public enum EpisodeOrder {

    /// The episode after `episode` of `season`, with a file on disk: later in
    /// the season, else the next season in play order (Specials last).
    /// Specials themselves have no "next": they are watched one by one.
    /// Skipping filler passes over episodes marked filler, as Melete's Skip
    /// filler does; mixed, anime canon and unmarked episodes are story.
    public static func next(
        after episode: Int,
        in season: Season,
        seasons: [SeasonSummary],
        skippingFiller: Bool = false
    ) -> NextEpisode {
        if let later = season.episodes
            .filter({ $0.episode > episode && plays($0, skippingFiller: skippingFiller) })
            .min(by: { $0.episode < $1.episode })
        {
            return .inSeason(later)
        }

        guard season.season != 0 else { return .none }

        let following = seasons
            .filter { $0.available > 0 && $0.season > season.season }
            .map(\.season)
            .min()
        return following.map { .firstOf(season: $0) } ?? .none
    }

    /// The first episode of a season that would play next: on disk, and
    /// not filler when skipping it.
    public static func first(in season: Season, skippingFiller: Bool = false) -> Episode? {
        season.episodes
            .filter { plays($0, skippingFiller: skippingFiller) }
            .min(by: { $0.episode < $1.episode })
    }

    private static func plays(_ episode: Episode, skippingFiller: Bool) -> Bool {
        !episode.files.isEmpty && !(skippingFiller && episode.fillerMark == .filler)
    }
}

/// How often progress is reported while playing.
public enum ProgressCadence {

    public static let interval: TimeInterval = 10

    /// Whether a report is due, given when the last one went.
    public static func isDue(lastReport: Date?, now: Date) -> Bool {
        guard let lastReport else { return true }
        return now.timeIntervalSince(lastReport) >= interval
    }
}
