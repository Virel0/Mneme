//
// Mneme is free software: you can redistribute it and/or modify it under the
// terms of the GNU General Public License as published by the Free Software
// Foundation, either version 3 of the License, or (at your option) any later
// version. See LICENSE.md.
//
// Copyright (c) 2026 Mneme contributors
//

import SwiftUI

/// Server address, then Quick Connect with a password as the alternative.
struct SignInFlow: View {

    @Environment(SessionStore.self)
    private var sessions

    @State
    private var model = SignInModel()

    #if os(tvOS)
    private static let spacing: CGFloat = 48
    private static let wordmarkHeight: CGFloat = 90
    private static let edge = RowLayout.edge
    #else
    private static let spacing: CGFloat = 28
    private static let wordmarkHeight: CGFloat = 44
    private static let edge = TouchLayout.edge * 1.5
    #endif

    var body: some View {
        ZStack(alignment: .leading) {
            Color.black.ignoresSafeArea()
            ArtBackdrop(art: "ArtSignIn")

            // On the picture's dark left side, as on the app's other full-page
            // pictures.
            VStack(alignment: .leading, spacing: Self.spacing) {
                Image("MnemeWordmark")
                    .resizable()
                    .scaledToFit()
                    .frame(maxHeight: Self.wordmarkHeight)

                switch model.step {
                case .address:
                    ServerAddressView(model: model)
                case let .signIn(server, version):
                    SignInView(model: model, server: server, version: version)
                }

                if let error = model.error {
                    Text(error)
                        .font(.callout)
                        .foregroundStyle(.red)
                }
            }
            .frame(maxWidth: 760, alignment: .leading)
            .padding(.horizontal, Self.edge)
        }
        .onAppear {
            model.signedIn = { server, login in
                sessions.add(server: server, login: login)
            }
        }
        .onDisappear {
            model.stop()
        }
    }
}

private struct ServerAddressView: View {

    let model: SignInModel

    @State
    private var address = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 32) {
            Text("Connect to your Melete server")
                .font(.title2)

            TextField("Server address", text: $address)
                .textContentType(.URL)
                .keyboardType(.URL)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
                .onSubmit(connect)

            Button(action: connect) {
                if model.isWorking {
                    ProgressView()
                } else {
                    Text("Connect")
                }
            }
            .disabled(model.isWorking)
        }
    }

    private func connect() {
        Task { await model.connect(to: address) }
    }
}

private struct SignInView: View {

    let model: SignInModel
    let server: URL
    let version: String

    @State
    private var usesPassword = false

    #if os(tvOS)
    private static let codeSize: CGFloat = 96
    #else
    private static let codeSize: CGFloat = 44
    #endif
    @State
    private var username = ""
    @State
    private var password = ""
    @State
    private var code = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 32) {
            Text("\(server.host() ?? server.absoluteString) · Melete \(version)")
                .font(.callout)
                .foregroundStyle(.secondary)

            if usesPassword, model.codeChallenge != nil {
                Text("Enter the six-digit code from your authenticator app.")

                TextField("Code", text: $code)
                    .keyboardType(.numberPad)
                    .textContentType(.oneTimeCode)
                    .onSubmit(finishSignIn)

                Button(action: finishSignIn) {
                    if model.isWorking {
                        ProgressView()
                    } else {
                        Text("Verify")
                    }
                }
                .disabled(model.isWorking || code.trimmingCharacters(in: .whitespaces).count < 6)

                Button("Back") {
                    code = ""
                    model.cancelCode()
                }
            } else if usesPassword {
                TextField("Username", text: $username)
                    .textContentType(.username)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                SecureField("Password", text: $password)
                    .textContentType(.password)
                    .onSubmit(signIn)

                Button(action: signIn) {
                    if model.isWorking {
                        ProgressView()
                    } else {
                        Text("Sign In")
                    }
                }
                .disabled(model.isWorking || username.isEmpty)

                Button("Use Quick Connect instead") {
                    usesPassword = false
                }
            } else {
                Text("On a phone or computer signed in to Melete, choose Sign in a device, and enter this code.")
                    .fixedSize(horizontal: false, vertical: true)

                Group {
                    if let code = model.quickConnectCode {
                        Text(code)
                            .font(.system(size: Self.codeSize, weight: .bold, design: .monospaced))
                            .kerning(Self.codeSize / 8)
                            .lineLimit(1)
                            .minimumScaleFactor(0.5)
                    } else {
                        LoadingMark()
                    }
                }
                .frame(height: Self.codeSize * 1.45)

                if SignInModel.asksByName(version: version) {
                    VStack(alignment: .leading, spacing: 12) {
                        Text(
                            model.askedUsername == nil
                                ? "Or give your username, and approve this device where you're signed in, without typing the code. At home only."
                                : "Look on a device where you're signed in. The code works too."
                        )
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                        TextField("Username", text: $username)
                            .textContentType(.username)
                            .autocorrectionDisabled()
                            .textInputAutocapitalization(.never)
                            .onSubmit { Task { await model.ask(username, server: server) } }
                    }
                }

                Button("Sign in with a password") {
                    usesPassword = true
                }
            }

            Button("Change server") {
                model.changeServer()
            }
        }
    }

    private func signIn() {
        Task { await model.signIn(server: server, username: username, password: password) }
    }

    private func finishSignIn() {
        Task { await model.finishSignIn(server: server, code: code) }
    }
}
