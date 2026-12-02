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

/// Watch Together on a touch screen, as the Apple TV's panel has it
/// (`TogetherPanel`): start a watch party on what's playing, a lasting one
/// or the account's own, or join one with its code; in one, its code, who's
/// in it, and leaving it.
struct TouchTogetherSheet: View {

    @Environment(\.dismiss)
    private var dismiss

    let session: PlayerSession

    @State
    private var code = ""
    @State
    private var name = ""
    @State
    private var isWorking = false
    @State
    private var problem: String?

    private var parties: WatchParties {
        session.parties
    }

    var body: some View {
        NavigationStack {
            Form {
                if let party = parties.party {
                    inParty(party)
                } else {
                    notInParty
                }

                if let problem {
                    Section {
                        Text(problem)
                            .foregroundStyle(.red)
                    }
                }
            }
            .navigationTitle("Watch Together")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .disabled(isWorking)
        }
        .presentationDetents([.medium, .large])
        .task {
            await parties.loadLasting()
        }
    }

    // MARK: - Not in one

    @ViewBuilder
    private var notInParty: some View {
        Section {
            Button("Start a Watch Party") {
                run { try await session.startParty() }
            }
        } header: {
            if let note = parties.endedNote {
                Text(note)
            }
        } footer: {
            Text("Play this in step with others: anyone in the party can play, pause and seek, and every player follows.")
        }

        Section {
            TextField("Party name", text: $name)
                .autocorrectionDisabled()
                .submitLabel(.go)
                .onSubmit(startLasting)
            Button("Start \(trimmedName.isEmpty ? "Lasting Party" : trimmedName)", action: startLasting)
                .disabled(trimmedName.isEmpty)
        } header: {
            Text("Lasting party")
        } footer: {
            Text("Keeps what it watches, to pick up next time from Home.")
        }

        let choices = parties.lasting.filter { $0.youMadeIt || $0.session != nil }
        if !choices.isEmpty {
            Section("Your watch parties") {
                ForEach(choices) { lasting in
                    Button(lasting.youMadeIt && lasting.session == nil ? "Watch This with \(lasting.name)" : "Join \(lasting.name)") {
                        run { try await session.enterParty(lasting) }
                    }
                }
            }
        }

        Section("Join with a code") {
            TextField("Code", text: $code)
                .textInputAutocapitalization(.characters)
                .autocorrectionDisabled()
                .font(.body.monospaced())
            Button("Join") {
                let code = code
                run { try await parties.join(code: code) }
            }
            .disabled(code.trimmingCharacters(in: .whitespaces).count < 6)
        }
    }

    private var trimmedName: String {
        String(name.trimmingCharacters(in: .whitespacesAndNewlines).prefix(60))
    }

    private func startLasting() {
        let name = trimmedName
        guard !name.isEmpty else { return }
        run { try await session.startLastingParty(named: name) }
    }

    // MARK: - In one

    @ViewBuilder
    private func inParty(_ party: WatchParty) -> some View {
        Section {
            Text(party.code)
                .font(.system(size: 40, weight: .bold, design: .monospaced))
                .textSelection(.enabled)
                .accessibilityLabel("Code \(party.code.map(String.init).joined(separator: " "))")
            if let waiting = session.partyWaitingLine {
                Text(waiting)
            }
        } header: {
            Text(party.party?.name ?? "Code")
        } footer: {
            Text("Others join with the code here, on an Apple TV or on Melete's web page.")
        }

        if let lasting = party.party, let skips = lasting.skipFiller {
            Section {
                if parties.lastingHere?.youMadeIt == true {
                    Toggle("Skip Filler", isOn: Binding(
                        get: { skips },
                        set: { on in run { try await parties.setSkipFiller(on) } }
                    ))
                } else {
                    LabeledContent("Skip Filler", value: skips ? "On" : "Off")
                }
            } footer: {
                Text("The next episode passes over filler, for everyone in \(lasting.name). Set by whoever made it.")
            }
        }

        Section("Watching") {
            ForEach(Array(party.members.enumerated()), id: \.offset) { _, member in
                LabeledContent(member.username, value: member.you ? "This \(PlayerSession.thisDevice)" : member.device)
            }
            ForEach(party.guests) { guest in
                LabeledContent(guest.name, value: "Guest")
            }
        }

        Section {
            if parties.isHost {
                Button("End for Everyone", role: .destructive) {
                    run { await parties.endForEveryone() }
                }
            }
            Button("Leave") {
                run { await parties.leave() }
            }
        } footer: {
            if parties.isHost, party.party != nil {
                Text("Ending it keeps the party and what it watched, to open again from Home.")
            }
        }
    }

    // MARK: - Helpers

    private func run(_ work: @escaping () async throws -> Void) {
        isWorking = true
        problem = nil
        Task {
            do {
                try await work()
            } catch let error as MeleteError {
                problem = TogetherPanel.words(for: error)
            } catch {
                problem = error.localizedDescription
            }
            isWorking = false
        }
    }
}
#endif
