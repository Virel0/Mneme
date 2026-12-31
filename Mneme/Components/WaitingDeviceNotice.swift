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

/// On Home, a device waiting to be signed in as this person: which one, the
/// code to compare with its screen, and letting it in or turning it away.
/// Not there at all while none is.
struct WaitingDeviceNotice: View {

    @Environment(Library.self)
    private var library

    var body: some View {
        let devices = library.devices
        ForEach(devices.shown) { device in
            let answer = devices.answer(to: device)
            HomeNotice(
                title: answer?.words ?? "\(device.deviceName) wants to sign in as you",
                detail: answer == nil ? device.check : nil
            ) {
                WaitingDeviceButtons(device: device)
            }
        }
    }
}

/// The two answers to a waiting device. Once one is given, the button that
/// was pressed is the one to put the outcome away with: the remote stays on
/// it, where a new button would lose it to a row and scroll the page past.
struct WaitingDeviceButtons: View {

    @Environment(Library.self)
    private var library

    let device: WaitingDevice

    var body: some View {
        let devices = library.devices
        let answer = devices.answer(to: device)
        if answer?.isApproval != false {
            ActionButton(title: answer == nil ? "Approve" : "OK", systemImage: "checkmark", isProminent: true) {
                if answer == nil {
                    Task { await devices.approve(device) }
                } else {
                    devices.clearAnswer()
                }
            }
        }
        if answer?.isApproval != true {
            ActionButton(
                title: answer == nil ? "Refuse" : "OK",
                systemImage: answer == nil ? "xmark" : "checkmark",
                isProminent: false
            ) {
                if answer == nil {
                    Task { await devices.refuse(device) }
                } else {
                    devices.clearAnswer()
                }
            }
        }
    }
}

extension DeviceSignIns {

    func answer(to device: WaitingDevice) -> Answer? {
        answer?.device.id == device.id ? answer : nil
    }
}

extension WaitingDevice {

    /// "K7M 2QX", as the device's own screen may group it.
    private var spacedCode: String {
        "\(code.prefix(3)) \(code.dropFirst(3))"
    }

    /// What to look at before letting it in.
    var check: String {
        "Approve it only if it shows \(spacedCode). It asked from \(address)."
    }
}
