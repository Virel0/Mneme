//
// Mneme is free software: you can redistribute it and/or modify it under the
// terms of the GNU General Public License as published by the Free Software
// Foundation, either version 3 of the License, or (at your option) any later
// version. See LICENSE.md.
//
// Copyright (c) 2026 Mneme contributors
//

import SwiftUI

/// A line on Home about something that can wait a moment but not be missed,
/// with what can be done about it: words over the page, and their buttons
/// beside them, or under them on a phone.
struct HomeNotice<Actions: View>: View {

    let title: String
    let detail: String?
    @ViewBuilder
    let actions: () -> Actions

    var body: some View {
        #if os(tvOS)
        HStack(spacing: 40) {
            words
            Spacer(minLength: 0)
            HStack(spacing: 20) {
                actions()
            }
        }
        .padding(.horizontal, 36)
        .padding(.vertical, 26)
        .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .padding(.horizontal, RowLayout.edge)
        .focusSection()
        #else
        VStack(alignment: .leading, spacing: 14) {
            words
            HStack(spacing: 10) {
                actions()
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .padding(.horizontal, TouchLayout.edge)
        #endif
    }

    private var words: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.headline)
            if let detail {
                Text(detail)
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .combine)
    }
}
