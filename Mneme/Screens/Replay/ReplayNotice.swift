//
// Mneme is free software: you can redistribute it and/or modify it under the
// terms of the GNU General Public License as published by the Free Software
// Foundation, either version 3 of the License, or (at your option) any later
// version. See LICENSE.md.
//
// Copyright (c) 2026 Mneme contributors
//

import SwiftUI

/// Home's line saying the year's Replay is ready, while it is news.
struct ReplayNotice: View {

    @Environment(Library.self)
    private var library
    @Environment(Router.self)
    private var router

    var body: some View {
        if let year = library.replay.year {
            HomeNotice(title: "Your \(String(year)) Replay is ready", detail: "Your year of movies, shows and anime, as a short story.") {
                ActionButton(title: "Play It", systemImage: "play.fill", isProminent: true) {
                    router.replay(year)
                }
                ActionButton(title: "Not Now", systemImage: "xmark", isProminent: false) {
                    library.replay.seen(year)
                }
            }
        }
    }
}
