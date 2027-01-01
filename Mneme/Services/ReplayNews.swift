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
import Observation

/// Whether Home has a new yearly Replay to tell of: in December and January,
/// once the server says there is a story, until it is opened or put away.
@MainActor
@Observable
final class ReplayNews {

    private let client: MeleteClient
    /// Kept per person: each has a Replay of their own.
    private let seenKey: String

    /// The year to tell of, if any.
    private(set) var year: Int?

    @ObservationIgnored
    private var asked: Int?

    init(client: MeleteClient, sessionName: String) {
        self.client = client
        seenKey = "replaySeen-\(sessionName)"
    }

    /// Asks once for each year's story; a server without one is asked again
    /// with the next load of Home.
    func check() async {
        guard let news = ReplaySeason.news() else {
            year = nil
            return
        }
        guard asked != news, !isSeen(news) else { return }
        guard let story = try? await client.replay(year: news, clock: ViewingClock(replayOf: news)) else { return }
        asked = news
        // It may have been opened from Profiles while this was asked.
        year = story.cards.isEmpty || isSeen(news) ? nil : news
    }

    private func isSeen(_ year: Int) -> Bool {
        UserDefaults.standard.integer(forKey: seenKey) >= year
    }

    /// Opened, or put away.
    func seen(_ year: Int) {
        let last = max(year, UserDefaults.standard.integer(forKey: seenKey))
        UserDefaults.standard.set(last, forKey: seenKey)
        if let news = self.year, news <= last {
            self.year = nil
        }
    }
}
