//
// Mneme is free software: you can redistribute it and/or modify it under the
// terms of the GNU General Public License as published by the Free Software
// Foundation, either version 3 of the License, or (at your option) any later
// version. See LICENSE.md.
//
// Copyright (c) 2026 Mneme contributors
//

import SwiftUI

/// A page's action: the app's capsule on the Apple TV, the system's button on
/// a touch screen.
struct ActionButton: View {

    let title: String
    let systemImage: String
    let isProminent: Bool
    let action: () -> Void

    var body: some View {
        #if os(tvOS)
        HeroActionButton(title: title, systemImage: systemImage, isProminent: isProminent, action: action)
        #else
        if isProminent {
            Button(action: action) {
                Label(title, systemImage: systemImage)
                    .foregroundStyle(.black)
                    .lineLimit(1)
            }
            .buttonStyle(.borderedProminent)
        } else {
            Button(title, systemImage: systemImage, action: action)
                .buttonStyle(.bordered)
                .lineLimit(1)
        }
        #endif
    }
}
