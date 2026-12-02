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

/// The lasting watch parties this account is in, on Home: each where it
/// picks up. Whoever made one opens it from here; anyone else in it joins
/// while it's open. Not there at all for an account in none: parties are
/// made from Together in the player.
struct WatchPartiesRow: View {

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

    var body: some View {
        // Always there, even empty, so its task runs.
        VStack(alignment: .leading, spacing: 0) {
            if !parties.lasting.isEmpty {
                VStack(alignment: .leading, spacing: RowLayout.headingSpacing) {
                    HStack(alignment: .firstTextBaseline, spacing: 24) {
                        Text("Watch Parties")
                            .font(.title3.weight(.semibold))
                        if let note {
                            Text(note)
                                .font(.callout)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.horizontal, RowLayout.edge)

                    ScrollView(.horizontal, showsIndicators: false) {
                        LazyHStack(alignment: .top, spacing: RowLayout.spacing) {
                            ForEach(parties.lasting) { lasting in
                                Button {
                                    enter(lasting)
                                } label: {
                                    PartyCard(party: lasting)
                                }
                                .buttonStyle(PosterCardStyle())
                            }
                        }
                        .padding(.vertical, RowLayout.verticalPadding)
                    }
                    .safeAreaPadding(.horizontal, RowLayout.edge)
                    .scrollClipDisabled()
                    .focusSection()
                    .disabled(isWorking)
                }
            }
        }
        .task {
            await parties.loadLasting()
        }
    }

    private func enter(_ lasting: Party) {
        note = Self.cannotEnter(lasting)
        guard note == nil else { return }
        isWorking = true
        Task {
            note = await Self.enter(lasting, parties: parties, router: router)
            isWorking = false
        }
    }

    /// Into the party and on to what it plays; what went wrong, if
    /// something did.
    static func enter(_ lasting: Party, parties: WatchParties, router: Router) async -> String? {
        do throws(MeleteError) {
            try await parties.enter(lasting)
            if let party = parties.party, let target = PlayTarget(party: party) {
                router.play(target)
            }
            return nil
        } catch {
            return words(for: error)
        }
    }

    /// Why selecting it can't start anything yet, if it can't.
    static func cannotEnter(_ lasting: Party) -> String? {
        if lasting.youMadeIt {
            // Opened with nothing to pick up, Melete would have nothing to
            // play.
            return lasting.place == nil && lasting.session == nil
                ? "\(lasting.name) hasn't watched anything yet: start it from Together in the player."
                : nil
        }
        return lasting.session == nil ? "\(lasting.owner) opens \(lasting.name). It can be joined here once it's open." : nil
    }

    static func words(for error: MeleteError) -> String {
        switch error {
        case .notFound: "That party is gone, or its session has closed."
        case .forbidden: "This account can't watch what that party is playing."
        default: error.localizedDescription
        }
    }
}

/// A lasting party: where it picks up, its name, and who's in it, marked
/// while it's open.
struct PartyCard: View {

    let party: Party
    var width = PartyCard.rowWidth

    static let rowWidth = RowLayout.baseWidth(columns: RowLayout.defaultColumns(for: .landscape))

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacing) {
            ArtworkImage(ArtworkSlot(path: picture?.path, kind: picture?.kind, width: width)) {
                ZStack {
                    Color(white: 0.12)
                    Image(systemName: "person.3.fill")
                        .font(.title2)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(width: width, height: width * 9 / 16)
            .clipShape(RoundedRectangle(cornerRadius: Metrics.radius, style: .continuous))
            .overlay(alignment: .topLeading) {
                if party.session != nil {
                    BadgeChip(kind: .open, title: "Open Now")
                        .padding(Metrics.badgeInset)
                }
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(party.name)
                    .font(Metrics.name)
                Text(Self.pickUp(party.place))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(party.people.map(\.username).joined(separator: ", "))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .lineLimit(1)
            .frame(width: width, alignment: .leading)
        }
        .accessibilityElement(children: .combine)
    }

    private enum Metrics {
        #if os(tvOS)
        static let spacing: CGFloat = 10
        static let radius: CGFloat = 12
        static let badgeInset: CGFloat = 12
        static let name = Font.footnote.weight(.semibold)
        #else
        // As a wide tile on Home (`TouchTile`).
        static let spacing: CGFloat = 6
        static let radius: CGFloat = 10
        static let badgeInset: CGFloat = 6
        static let name = Font.subheadline.weight(.semibold)
        #endif
    }

    private var picture: (path: String, kind: ArtworkKind)? {
        if let still = party.place?.still {
            return (still, .still)
        }
        return party.place?.backdrop.map { ($0, .backdrop) }
    }

    /// "Naruto · S1:E26", or the film; "Nothing watched yet" for a new one.
    static func pickUp(_ place: PartyEntry?) -> String {
        guard let place else { return "Nothing watched yet" }
        let code = place.season.flatMap { season in place.episode.flatMap { Format.episodeCode(season: season, episode: $0) } }
        return [place.title, code].compactMap(\.self).joined(separator: " · ")
    }
}
