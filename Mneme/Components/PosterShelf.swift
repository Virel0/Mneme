//
// Mneme is free software: you can redistribute it and/or modify it under the
// terms of the GNU General Public License as published by the Free Software
// Foundation, either version 3 of the License, or (at your option) any later
// version. See LICENSE.md.
//
// Copyright (c) 2026 Mneme contributors
//

import SwiftUI

/// A heading over a sideways row of named posters, each doing something when
/// pressed: the look of requests and collections, on either platform.
struct PosterShelf: View {

    struct Item: Identifiable {
        let id: String
        let poster: String?
        let title: String
        let caption: String?
        let action: () -> Void
    }

    let title: String
    let items: [Item]

    var body: some View {
        #if os(tvOS)
        PosterStrip(title: title, items: items) { item in
            Button(action: item.action) {
                PosterCard(poster: item.poster, title: item.title, caption: item.caption)
            }
            .buttonStyle(PosterCardStyle())
        }
        #else
        TouchPosterRow(title: title, items: items) { item in
            Button(action: item.action) {
                TouchPoster(poster: item.poster, title: item.title, caption: item.caption)
            }
            .buttonStyle(.plain)
        }
        #endif
    }
}

/// A block of a page to read. On the Apple TV the remote can rest on it, or
/// a page of nothing but words would never scroll to them.
struct ReadingPanel<Content: View>: View {

    @FocusState
    private var isFocused: Bool

    @ViewBuilder
    let content: () -> Content

    var body: some View {
        #if os(tvOS)
        content()
            .padding(36)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(.white.opacity(isFocused ? 0.16 : 0.07), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
            .focusable()
            .focused($isFocused)
            .animation(.easeOut(duration: 0.15), value: isFocused)
        #else
        content()
            .padding(16)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        #endif
    }
}
