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

struct SegmentGuideTests {

    private func segment(_ start: Double, _ end: Double) -> Segment {
        Segment(startSeconds: start, endSeconds: end, source: "audio")
    }

    private func guide(
        intro: Segment? = nil,
        recap: Segment? = nil,
        preview: Segment? = nil,
        credits: Segment? = nil,
        duration: Double? = 1500
    ) -> SegmentGuide {
        SegmentGuide(
            segments: FileSegments(scanned: true, intro: intro, credits: credits, recap: recap, preview: preview),
            duration: duration
        )
    }

    @Test
    func `offers the intro while it plays`() {
        let guide = guide(intro: segment(60, 150))
        #expect(guide.skip(at: 59) == nil)
        #expect(guide.skip(at: 60) == SkipOffer(kind: .intro, end: 150))
        #expect(guide.skip(at: 140) == SkipOffer(kind: .intro, end: 150))
        #expect(guide.skip(at: 150) == nil)
    }

    @Test
    func `marks an intro the viewer hasn't heard`() {
        var intro = segment(60, 150)
        intro.new = true
        #expect(guide(intro: intro).skip(at: 90) == SkipOffer(kind: .intro, end: 150, isNew: true))
        #expect(guide(intro: segment(60, 150)).skip(at: 90)?.isNew == false)
    }

    @Test
    func `drops the offer in the last seconds`() {
        // Pressing Skip two seconds before the end would jump two seconds.
        let guide = guide(intro: segment(60, 150))
        #expect(guide.skip(at: 148) == nil)
    }

    @Test
    func `recap comes before an overlapping intro`() {
        let guide = guide(intro: segment(30, 120), recap: segment(0, 60))
        #expect(guide.skip(at: 40)?.kind == .recap)
        #expect(guide.skip(at: 70)?.kind == .intro)
    }

    @Test
    func `recaps off offers no recap`() {
        let guide = guide(intro: segment(200, 290), recap: segment(0, 60))
        #expect(guide.skip(at: 10, recaps: .off) == nil)
        #expect(guide.skip(at: 10)?.kind == .recap)
    }

    @Test
    func `a recap running into the intro is one skip`() {
        let guide = guide(intro: segment(63, 150), recap: segment(0, 60))
        let offer = guide.skip(at: 10)
        #expect(offer == SkipOffer(kind: .recap, end: 150, introStart: 63))
        #expect(offer?.title == "Skip Recap and Intro")
        // Offered to the recap's end, then the intro's own offer.
        #expect(guide.skip(at: 59)?.kind == .recap)
        #expect(guide.skip(at: 63)?.kind == .intro)
    }

    @Test
    func `a recap further from the intro is its own skip`() {
        #expect(guide(intro: segment(70, 150), recap: segment(0, 60)).skip(at: 10) == SkipOffer(kind: .recap, end: 60))
    }

    @Test
    func `recaps skip by themselves only when automatic`() {
        let recap = SkipOffer(kind: .recap, end: 60)
        #expect(SegmentGuide.autoSkipEnd(for: recap, recaps: .manual, skipsIntros: true) == nil)
        #expect(SegmentGuide.autoSkipEnd(for: recap, recaps: .automatic, skipsIntros: false) == 60)
        let intro = SkipOffer(kind: .intro, end: 150)
        #expect(SegmentGuide.autoSkipEnd(for: intro, recaps: .automatic, skipsIntros: false) == nil)
        #expect(SegmentGuide.autoSkipEnd(for: intro, recaps: .off, skipsIntros: true) == 150)
    }

    @Test
    func `a joined skip stops at an intro that is new or not skipped`() {
        let joined = SkipOffer(kind: .recap, end: 150, introStart: 63)
        #expect(SegmentGuide.autoSkipEnd(for: joined, recaps: .automatic, skipsIntros: true) == 150)
        #expect(SegmentGuide.autoSkipEnd(for: joined, recaps: .automatic, skipsIntros: false) == 63)
        let newIntro = SkipOffer(kind: .recap, end: 150, isNew: true, introStart: 63)
        #expect(SegmentGuide.autoSkipEnd(for: newIntro, recaps: .automatic, skipsIntros: true) == 63)
    }

    @Test
    func `credits are never skipped`() {
        let guide = guide(credits: segment(1400, 1500))
        #expect(guide.skip(at: 1450) == nil)
    }

    @Test
    func `next up starts at the credits`() {
        #expect(guide(credits: segment(1380, 1500)).nextUpStart == 1380)
    }

    @Test
    func `next up falls back to before the end`() {
        #expect(guide(duration: 1500).nextUpStart == 1480)
        #expect(guide(duration: nil).nextUpStart == nil)
    }
}

struct EpisodeOrderTests {

    private func episode(_ number: Int, onDisk: Bool = true, filler: String? = nil) -> Episode {
        Episode(
            episode: number,
            name: nil,
            overview: nil,
            airDate: nil,
            runtimeMinutes: nil,
            still: nil,
            files: onDisk ? [MediaFile(id: number, path: "e\(number).mkv", size: 1, modifiedAt: 0)] : [],
            filler: filler
        )
    }

    private let seasons = [
        SeasonSummary(season: 0, episodes: 2, available: 2),
        SeasonSummary(season: 1, episodes: 3, available: 3),
        SeasonSummary(season: 2, episodes: 3, available: 0),
        SeasonSummary(season: 3, episodes: 2, available: 2),
    ]

    @Test
    func `next in the same season`() {
        let season = Season(season: 1, episodes: [episode(1), episode(2), episode(3)])
        #expect(EpisodeOrder.next(after: 1, in: season, seasons: seasons) == .inSeason(episode(2)))
    }

    @Test
    func `skips episodes not on disk`() {
        let season = Season(season: 1, episodes: [episode(1), episode(2, onDisk: false), episode(3)])
        #expect(EpisodeOrder.next(after: 1, in: season, seasons: seasons) == .inSeason(episode(3)))
    }

    @Test
    func `moves to the next season with something on disk`() {
        // Season 2 has nothing on disk, so the next is season 3.
        let season = Season(season: 1, episodes: [episode(1), episode(2), episode(3)])
        #expect(EpisodeOrder.next(after: 3, in: season, seasons: seasons) == .firstOf(season: 3))
    }

    @Test
    func `the last episode has no next`() {
        let season = Season(season: 3, episodes: [episode(1), episode(2)])
        #expect(EpisodeOrder.next(after: 2, in: season, seasons: seasons) == .none)
    }

    @Test
    func `specials do not run on`() {
        let specials = Season(season: 0, episodes: [episode(1), episode(2)])
        #expect(EpisodeOrder.next(after: 1, in: specials, seasons: seasons) == .inSeason(episode(2)))
        #expect(EpisodeOrder.next(after: 2, in: specials, seasons: seasons) == .none)
    }

    @Test
    func `skipping filler passes over filler and nothing else`() {
        let season = Season(season: 1, episodes: [
            episode(1), episode(2, filler: "filler"), episode(3, filler: "filler"),
            episode(4, filler: "mixed"), episode(5, filler: "anime-canon"),
        ])
        #expect(EpisodeOrder.next(after: 1, in: season, seasons: seasons) == .inSeason(episode(2, filler: "filler")))
        let afterOne = EpisodeOrder.next(after: 1, in: season, seasons: seasons, skippingFiller: true)
        #expect(afterOne == .inSeason(episode(4, filler: "mixed")))
        let afterFour = EpisodeOrder.next(after: 4, in: season, seasons: seasons, skippingFiller: true)
        #expect(afterFour == .inSeason(episode(5, filler: "anime-canon")))
    }

    @Test
    func `filler at the end of a season goes on to the next`() {
        let season = Season(season: 1, episodes: [episode(1), episode(2, filler: "filler"), episode(3, filler: "filler")])
        #expect(EpisodeOrder.next(after: 1, in: season, seasons: seasons, skippingFiller: true) == .firstOf(season: 3))
    }

    @Test
    func `the first of a season skips filler too`() {
        let season = Season(season: 3, episodes: [episode(1, filler: "filler"), episode(2)])
        #expect(EpisodeOrder.first(in: season) == episode(1, filler: "filler"))
        #expect(EpisodeOrder.first(in: season, skippingFiller: true) == episode(2))
        let allFiller = Season(season: 3, episodes: [episode(1, filler: "filler")])
        #expect(EpisodeOrder.first(in: allFiller, skippingFiller: true) == nil)
    }
}

struct ProgressCadenceTests {

    @Test
    func `first report is always due`() {
        #expect(ProgressCadence.isDue(lastReport: nil, now: .now))
    }

    @Test
    func `reports every ten seconds`() {
        let start = Date(timeIntervalSince1970: 1000)
        #expect(!ProgressCadence.isDue(lastReport: start, now: start.addingTimeInterval(9)))
        #expect(ProgressCadence.isDue(lastReport: start, now: start.addingTimeInterval(10)))
    }
}
