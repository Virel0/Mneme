//
// Mneme is free software: you can redistribute it and/or modify it under the
// terms of the GNU General Public License as published by the Free Software
// Foundation, either version 3 of the License, or (at your option) any later
// version. See LICENSE.md.
//
// Copyright (c) 2026 Mneme contributors
//

#if os(iOS)
import MeleteKit
import SwiftUI

/// The lasting watch parties this account is in, on Home, as the Apple TV
/// shows them (`WatchPartiesRow`): not there at all for an account in none.
struct TouchWatchPartiesRow: View {

    @Environment(\.horizontalSizeClass)
    private var sizeClass
    @Environment(Library.self)
    private var library
    @Environment(Router.self)
    private var router

    @State
    private var isWorking = false
    @State
    private var note: String?

    private var parties: WatchParties {
        library.parties
    }

    /// The widths of `TouchTileRow`'s wide tiles, so this row matches Home's.
    private var cardWidth: CGFloat {
        sizeClass == .regular ? 300 : 240
    }

    var body: some View {
        // Always there, even empty, so its task runs.
        VStack(alignment: .leading, spacing: 6) {
            if !parties.lasting.isEmpty {
                TouchShelf(title: "Watch Parties") {
                    ForEach(parties.lasting) { lasting in
                        Button {
                            enter(lasting)
                        } label: {
                            PartyCard(party: lasting, width: cardWidth)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .disabled(isWorking)

                if let note {
                    Text(note)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, TouchLayout.edge)
                }
            }
        }
        .task {
            await parties.loadLasting()
        }
    }

    private func enter(_ lasting: Party) {
        note = WatchPartiesRow.cannotEnter(lasting)
        guard note == nil else { return }
        isWorking = true
        Task {
            note = await WatchPartiesRow.enter(lasting, parties: parties, router: router)
            isWorking = false
        }
    }
}
#endif
