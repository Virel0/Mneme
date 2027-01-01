//
// Mneme is free software: you can redistribute it and/or modify it under the
// terms of the GNU General Public License as published by the Free Software
// Foundation, either version 3 of the License, or (at your option) any later
// version. See LICENSE.md.
//
// Copyright (c) 2026 Mneme contributors
//

import Foundation

public struct Health: Codable, Sendable {
    public let status: String
    public let version: String
}

public struct User: Codable, Hashable, Sendable {
    public let id: Int
    public let username: String
    public let isAdmin: Bool
    /// Where their profile picture is fetched from; nil without one, and
    /// from a server older than profile pictures.
    public let avatarUrl: String?
}

public struct LoginRequest: Codable, Sendable {
    public let username: String
    public let password: String
    public let deviceName: String
}

public struct LoginResponse: Codable, Sendable {
    /// Starts with `mlt_`. The server shows it only once.
    public let token: String
    public let user: User
}

public struct QuickConnectRequest: Codable, Sendable {
    public let deviceName: String
    /// Who is signing in, if known: Melete 0.17 then shows the device to
    /// them, to approve without typing the code. An older one ignores it.
    public let username: String?
}

public struct QuickConnectCode: Codable, Sendable {
    /// Six letters and digits to show on screen.
    public let code: String
    /// Sent only to the poll. Starts with `mqc_`.
    public let secret: String
    public let expiresIn: Int
}

/// The password was right and the account has two-factor sign-in on: the
/// sign-in finishes with this challenge and a code from the authenticator.
public struct SecondFactorNeeded: Codable, Sendable {
    public let error: String
    /// What the code is: `totp`, six digits from an authenticator app.
    public let secondFactor: String
    /// Starts with `m2f_`. Finishes the sign-in once.
    public let challenge: String
    /// Seconds the challenge lasts.
    public let expiresIn: Int
}

public struct SecondFactorRequest: Codable, Sendable {
    public let challenge: String
    public let code: String
}

public enum SignInResult: Sendable {
    case signedIn(LoginResponse)
    case codeNeeded(SecondFactorNeeded)
}

public struct QuickConnectPoll: Codable, Sendable {
    public let secret: String
}

public enum QuickConnectState: Sendable {
    case waiting
    case approved(LoginResponse)
}

public extension MeleteClient {

    func health() async throws(MeleteError) -> Health {
        try await send(Endpoint(.get, "api/v1/health"))
    }

    /// Signs in, or, for an account with two-factor sign-in on, answers the
    /// challenge to finish with `finishSignIn(challenge:code:)`. A wrong
    /// username or password is `.unauthorized`.
    func signIn(username: String, password: String, deviceName: String) async throws(MeleteError) -> SignInResult {
        let (data, status) = try await perform(Endpoint<LoginResponse>(
            .post,
            "api/v1/auth/login",
            json: LoginRequest(username: username, password: password, deviceName: deviceName)
        ))
        if status == 401, let needed = try? JSONDecoder.melete.decode(SecondFactorNeeded.self, from: data) {
            return .codeNeeded(needed)
        }
        guard (200 ..< 300).contains(status) else {
            throw MeleteError(status: status, data: data)
        }
        do {
            return try .signedIn(JSONDecoder.melete.decode(LoginResponse.self, from: data))
        } catch {
            throw .decoding(String(describing: error))
        }
    }

    /// Finishes a two-factor sign-in. A wrong code is `.unauthorized`, and a
    /// challenge that ran out, after five minutes, is a 410.
    func finishSignIn(challenge: String, code: String) async throws(MeleteError) -> LoginResponse {
        try await send(Endpoint(
            .post,
            "api/v1/auth/login/second-factor",
            json: SecondFactorRequest(challenge: challenge, code: code)
        ))
    }

    func signOut() async throws(MeleteError) {
        _ = try await send(Endpoint<NoContent>(.post, "api/v1/auth/logout"))
    }

    func me() async throws(MeleteError) -> User {
        try await send(Endpoint(.get, "api/v1/me"))
    }

    func startQuickConnect(deviceName: String, username: String? = nil) async throws(MeleteError) -> QuickConnectCode {
        try await send(Endpoint(
            .post,
            "api/v1/auth/quick-connect",
            json: QuickConnectRequest(deviceName: deviceName, username: username)
        ))
    }

    /// Answers `.waiting` until someone approves the code, then the session,
    /// once. Throws `.notFound` when the code has run out.
    func pollQuickConnect(secret: String) async throws(MeleteError) -> QuickConnectState {
        let (data, status) = try await sendReturningStatus(Endpoint<LoginResponse>(
            .post,
            "api/v1/auth/quick-connect/poll",
            json: QuickConnectPoll(secret: secret)
        ))
        guard status == 200 else { return .waiting }
        do {
            return try .approved(JSONDecoder.melete.decode(LoginResponse.self, from: data))
        } catch {
            throw .decoding(String(describing: error))
        }
    }
}
