//
// Mneme is free software: you can redistribute it and/or modify it under the
// terms of the GNU General Public License as published by the Free Software
// Foundation, either version 3 of the License, or (at your option) any later
// version. See LICENSE.md.
//
// Copyright (c) 2026 Mneme contributors
//

import Foundation
import MeleteKit
import Observation

/// The devices waiting for this person to sign them in: ones that gave their
/// username when they asked for a code, from home or through Melete's tunnel
/// (Melete 0.17). Empty when none is, or the server is older. Kept from the
/// event stream's `sign_in`.
@MainActor
@Observable
final class DeviceSignIns {

    private let client: MeleteClient

    /// What came of answering a device.
    struct Answer {
        let device: WaitingDevice
        /// Which of the two answers it was.
        let isApproval: Bool
        let words: String
    }

    private(set) var waiting: [WaitingDevice] = []
    /// The last answer, until it has been read.
    private(set) var answer: Answer?
    /// While one is on its way, another is not taken. The buttons stay as
    /// they are: one greyed out would lose the remote.
    @ObservationIgnored
    private var isAnswering = false

    /// The devices to show: the ones waiting, and the one just answered in
    /// its place until its answer has been read.
    var shown: [WaitingDevice] {
        guard let answered = answer?.device, !waiting.contains(where: { $0.id == answered.id }) else { return waiting }
        return [answered] + waiting
    }

    @ObservationIgnored
    private var expiry: Task<Void, Never>?

    init(client: MeleteClient) {
        self.client = client
    }

    func load() async {
        if let list = try? await client.waitingDevices() {
            take(list)
        }
    }

    /// The list as the server has it now, less what has run out. A stream
    /// opened again says nothing when nobody is waiting any more, so each is
    /// also dropped here when its code runs out.
    func take(_ list: [WaitingDevice]) {
        expiry?.cancel()
        waiting = list.filter { $0.expiresAt > Self.now }
        guard let next = waiting.map(\.expiresAt).min() else { return }
        expiry = Task { [weak self] in
            try? await Task.sleep(for: .seconds(max(1, next - Self.now)))
            guard !Task.isCancelled, let self else { return }
            take(waiting)
        }
    }

    /// Signs the device in as this person.
    func approve(_ device: WaitingDevice) async {
        await send(device, isApproval: true, done: "Signed in “\(device.deviceName)” as you.") { () async throws(MeleteError) in
            _ = try await client.approveQuickConnect(code: device.code)
        }
    }

    /// Turns it away; nothing more from its address is shown for an hour.
    func refuse(_ device: WaitingDevice) async {
        await send(
            device,
            isApproval: false,
            done: "Turned “\(device.deviceName)” away. Nothing more from its address is shown to you for an hour."
        ) { () async throws(MeleteError) in
            _ = try await client.refuseQuickConnect(code: device.code)
        }
    }

    /// The answer has been read. A device it failed for is asked about again.
    func clearAnswer() {
        answer = nil
    }

    private func send(
        _ device: WaitingDevice,
        isApproval: Bool,
        done: String,
        _ request: () async throws(MeleteError) -> Void
    ) async {
        guard !isAnswering else { return }
        isAnswering = true
        defer { isAnswering = false }
        var words = done
        do throws(MeleteError) {
            try await request()
            waiting.removeAll { $0.id == device.id }
        } catch .notFound {
            waiting.removeAll { $0.id == device.id }
            words = "That code has run out. Start again on the device."
        } catch {
            words = error.localizedDescription
        }
        answer = Answer(device: device, isApproval: isApproval, words: words)
    }

    private static var now: Int {
        Int(Date.now.timeIntervalSince1970)
    }
}
