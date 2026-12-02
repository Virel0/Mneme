//
// Mneme is free software: you can redistribute it and/or modify it under the
// terms of the GNU General Public License as published by the Free Software
// Foundation, either version 3 of the License, or (at your option) any later
// version. See LICENSE.md.
//
// Copyright (c) 2026 Mneme contributors
//

import MeleteKit
import SwiftUI

/// What a long anime's filler data says an episode is, beside its length
/// and date (Melete 0.12). Canon, the usual, says nothing.
struct FillerTag: View {

    let mark: FillerMark

    var body: some View {
        if let text = Self.text(mark) {
            Text(text)
                .font(.caption2.weight(.semibold))
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(.white.opacity(mark == .filler ? 0.22 : 0.12), in: Capsule())
        }
    }

    /// Filler is the one to skip, so its tag is brighter; mixed and anime
    /// canon episodes are story, and canon is most of them.
    static func text(_ mark: FillerMark) -> String? {
        switch mark {
        case .filler: "Filler"
        case .mixed: "Part Filler"
        case .animeCanon: "Anime Canon"
        case .canon: nil
        }
    }
}

/// The credit the filler data asks for wherever its marks are shown; on a
/// phone it opens the dataset's page.
struct FillerCredit: View {

    let source: FillerSource

    var body: some View {
        #if os(tvOS)
        label
        #else
        if let url = URL(string: source.url) {
            Link(destination: url) { label }
        } else {
            label
        }
        #endif
    }

    private var label: some View {
        Text(source.credit)
            .font(.caption)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}
