//
// Mneme is free software: you can redistribute it and/or modify it under the
// terms of the GNU General Public License as published by the Free Software
// Foundation, either version 3 of the License, or (at your option) any later
// version. See LICENSE.md.
//
// Copyright (c) 2026 Mneme contributors
//

import Foundation
@testable import MeleteKit
import Testing

struct EventStreamParserTests {

    private func parse(_ lines: [String]) -> [ServerEvent] {
        var parser = EventStreamParser()
        return lines.compactMap { parser.feed($0) }
    }

    @Test
    func `reads an event and its data`() {
        let events = parse(["event: library", #"data: {"version": 3}"#, ""])
        #expect(events == [ServerEvent(name: "library", data: Data(#"{"version": 3}"#.utf8))])
    }

    @Test
    func `joins several data lines`() {
        let events = parse(["event: requests", "data: [", "data: ]", ""])
        #expect(events.first?.data == Data("[\n]".utf8))
    }

    @Test
    func `ignores keep alive comments`() {
        #expect(parse([": keep-alive", ""]).isEmpty)
    }

    @Test
    func `starts afresh after each message`() {
        let events = parse(["event: library", "data: 1", "", "data: 2", ""])
        #expect(events.map(\.name) == ["library", "message"])
    }

    @Test
    func `keeps colons inside the value`() {
        let events = parse(["event: scan", #"data: {"a":"b"}"#, ""])
        #expect(events.first?.data == Data(#"{"a":"b"}"#.utf8))
    }

    @Test(arguments: ["\n", "\r\n", "\r"])
    func `reads bytes, whatever ends a line`(_ end: String) {
        let stream = ["event: library", #"data: {"title": "Amélie"}"#, "", ": keep-alive", "", "data: 2", "", ""].joined(separator: end)
        var parser = EventStreamParser()
        let events = stream.utf8.compactMap { parser.feed($0) }
        #expect(events == [
            ServerEvent(name: "library", data: Data(#"{"title": "Amélie"}"#.utf8)),
            ServerEvent(name: "message", data: Data("2".utf8)),
        ])
    }

    /// Through `URLSession`, whose own way of reading lines loses the blank
    /// ones.
    @Test
    func `the client hands on each event of a stream`() async throws {
        URLProtocol.registerClass(EventReply.self)
        defer { URLProtocol.unregisterClass(EventReply.self) }
        let client = try MeleteClient(baseURL: #require(URL(string: "http://\(EventReply.host)")))

        var names: [String] = []
        for try await event in client.events() {
            names.append(event.name)
        }
        #expect(names == ["library", "requests"])
    }
}

/// Answers its own host alone with a short event stream.
private final class EventReply: URLProtocol {

    static let host = "events.test"

    override class func canInit(with request: URLRequest) -> Bool {
        request.url?.host() == host
    }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest {
        request
    }

    override func startLoading() {
        guard let url = request.url,
              let response = HTTPURLResponse(
                  url: url,
                  statusCode: 200,
                  httpVersion: nil,
                  headerFields: ["Content-Type": "text/event-stream"]
              )
        else { return }
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: Data("event: library\ndata: {}\n\n: keep-alive\n\nevent: requests\ndata: []\n\n".utf8))
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}
