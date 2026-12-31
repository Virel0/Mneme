//
// Mneme is free software: you can redistribute it and/or modify it under the
// terms of the GNU General Public License as published by the Free Software
// Foundation, either version 3 of the License, or (at your option) any later
// version. See LICENSE.md.
//
// Copyright (c) 2026 Mneme contributors
//

import SwiftUI

/// A name, a bar as long as its share of the longest, and its time.
struct TimeBar {
    let name: String
    let minutes: Int
}

struct TimeBars: View {

    let bars: [TimeBar]
    var font = ReplayMetrics.words

    #if os(tvOS)
    private static let height: CGFloat = 16
    private static let spacing: CGFloat = 26
    #else
    private static let height: CGFloat = 8
    private static let spacing: CGFloat = 14
    #endif

    var body: some View {
        let most = max(bars.map(\.minutes).max() ?? 1, 1)
        VStack(alignment: .leading, spacing: Self.spacing) {
            // By place: two people may share a name.
            ForEach(Array(bars.enumerated()), id: \.offset) { _, bar in
                VStack(alignment: .leading, spacing: Self.spacing / 3) {
                    HStack {
                        Text(bar.name)
                            .lineLimit(1)
                        Spacer(minLength: 12)
                        Text(Format.shortTime(minutes: bar.minutes))
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                    }
                    .font(font)
                    GeometryReader { proxy in
                        Capsule()
                            .fill(Color.mnemeViolet)
                            .frame(width: max(Self.height, proxy.size.width * CGFloat(bar.minutes) / CGFloat(most)))
                    }
                    .frame(height: Self.height)
                    .background(.white.opacity(0.1), in: Capsule())
                }
                .accessibilityElement(children: .combine)
            }
        }
        .frame(maxWidth: .infinity)
    }
}

/// Time as columns side by side, the fullest in the wordmark's cyan.
struct TimeColumns: View {

    struct Column: Identifiable {
        let id: Int
        /// Under it; nil to leave the place blank.
        let label: String?
        /// Said for it.
        let name: String
        let minutes: Int
    }

    let columns: [Column]
    /// The fullest one's id.
    let fullest: Int?
    let height: CGFloat

    /// Closer together when there are many, as a month's days.
    private var spacing: CGFloat {
        #if os(tvOS)
        columns.count > 12 ? 10 : 22
        #else
        columns.count > 12 ? 3 : 6
        #endif
    }

    var body: some View {
        let most = max(columns.map(\.minutes).max() ?? 1, 1)
        HStack(alignment: .bottom, spacing: spacing) {
            ForEach(columns) { column in
                let isFullest = column.id == fullest
                VStack(spacing: 8) {
                    RoundedRectangle(cornerRadius: min(6, spacing), style: .continuous)
                        .fill(isFullest ? Color.mnemeCyan : Color.mnemeViolet)
                        .frame(height: max(3, height * CGFloat(column.minutes) / CGFloat(most)))
                    Text(column.label ?? " ")
                        .font(ReplayMetrics.note.weight(isFullest ? .bold : .regular))
                        .foregroundStyle(isFullest ? .primary : .secondary)
                        // A day's number may be wider than its column.
                        .fixedSize()
                        .frame(width: 0)
                }
                .frame(maxWidth: .infinity)
                .accessibilityElement()
                .accessibilityLabel("\(column.name), \(Format.shortTime(minutes: column.minutes))")
            }
        }
    }
}
