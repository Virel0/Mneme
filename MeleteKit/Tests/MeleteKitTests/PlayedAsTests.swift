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

struct PlayedAsTests {

    @Test
    func `says a movie, a series, or a series with its season and episode`() {
        #expect(PlayedAs.movie(7).query == [URLQueryItem(name: "movie", value: "7")])
        #expect(PlayedAs.series(3).query == [URLQueryItem(name: "series", value: "3")])
        #expect(
            PlayedAs.episode(series: 3, season: 2, episode: 36).query == [
                URLQueryItem(name: "series", value: "3"),
                URLQueryItem(name: "season", value: "2"),
                URLQueryItem(name: "episode", value: "36"),
            ]
        )
    }
}
