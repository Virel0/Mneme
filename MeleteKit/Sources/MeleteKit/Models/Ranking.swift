//
// Mneme is free software: you can redistribute it and/or modify it under the
// terms of the GNU General Public License as published by the Free Software
// Foundation, either version 3 of the License, or (at your option) any later
// version. See LICENSE.md.
//
// Copyright (c) 2026 Mneme contributors
//

import Foundation

/// How a title was, before it is held against others.
public enum RankingFeeling: String, Codable, CaseIterable, Sendable {
    case liked
    case fine
    case disliked
}

/// A finished title's place in the viewer's own order (Melete 0.17).
public struct Ranking: Codable, Hashable, Identifiable, Sendable {
    /// Names it in a question, as `RankingQuestion.than`.
    public let id: Int
    /// 1 is the best.
    public let place: Int
    public let feeling: RankingFeeling
    /// Out of 10, worked out from the place.
    public let score: Double
    /// `S`, `A`, `B`, `C` or `D`.
    public let tier: String
    /// Unix seconds.
    public let rankedAt: Int
    public let title: BriefTitle
}

public struct RankingList: Codable, Sendable {
    public let list: String
    /// Best first.
    public let items: [Ranking]
}

public struct UnrankedList: Codable, Sendable {

    public struct Item: Codable, Hashable, Sendable {
        public let title: BriefTitle
        /// Unix seconds.
        public let finishedAt: Int
    }

    public let list: String
    /// All of them, given or not.
    public let total: Int
    /// Last finished first.
    public let items: [Item]
}

/// Which was liked more: the title being ranked, or this one?
public struct RankingQuestion: Codable, Hashable, Sendable {
    public let than: Int
    public let title: BriefTitle
    /// Questions left at most, with this one.
    public let left: Int
}

/// What an answer led to: another question, or the title's place.
public struct RankingStep: Codable, Sendable {
    public let list: String
    public let ranked: Ranking?
    public let question: RankingQuestion?
}

public struct RankingAnswer: Codable, Hashable, Sendable {

    public enum Preference: String, Codable, Sendable {
        /// The title being ranked.
        case this
        /// The one it was held against.
        case that
        case neither
    }

    public let than: Int
    public let prefer: Preference

    public init(than: Int, prefer: Preference) {
        self.than = than
        self.prefer = prefer
    }
}

public struct RankingRequest: Codable, Sendable {
    public let feeling: RankingFeeling
    public let answers: [RankingAnswer]
}

public extension MeleteClient {

    /// The viewer's ranking of a kind.
    func ranking(of kind: WatchedKind) async throws(MeleteError) -> [Ranking] {
        let list: RankingList = try await send(Endpoint(
            .get,
            "api/v1/me/rankings",
            query: [URLQueryItem(name: "list", value: kind.rawValue)]
        ))
        return list.items
    }

    /// What was finished of a kind and has no place yet.
    func unranked(of kind: WatchedKind, limit: Int) async throws(MeleteError) -> UnrankedList {
        try await send(Endpoint(
            .get,
            "api/v1/me/rankings/unranked",
            query: [URLQueryItem(name: "list", value: kind.rawValue), URLQueryItem(name: "limit", value: String(limit))]
        ))
    }

    /// Sends every answer so far: nothing is kept until the step has a
    /// place, so leaving the last answer out undoes it. A 409 means the
    /// ranking changed meanwhile, and the asking begins again.
    func rank(
        _ title: BriefTitle,
        feeling: RankingFeeling,
        answers: [RankingAnswer]
    ) async throws(MeleteError) -> RankingStep {
        try await send(Endpoint(
            .post,
            "api/v1/me/rankings/\(title.kind)/\(title.id)",
            json: RankingRequest(feeling: feeling, answers: answers)
        ))
    }

    /// Takes a title out of the ranking.
    func unrank(_ title: BriefTitle) async throws(MeleteError) {
        _ = try await send(Endpoint<NoContent>(.delete, "api/v1/me/rankings/\(title.kind)/\(title.id)"))
    }
}
