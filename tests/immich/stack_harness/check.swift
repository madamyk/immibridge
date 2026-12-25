// Run from the repository root with swiftc ImmiBridge/ImmiBridge/Core/*.swift
// tests/immich/stack_harness/check.swift -o /tmp/check-stacks && /tmp/check-stacks
import Foundation

private final class Fixture: URLProtocol {
    static var members: [String] = []
    static var writes = 0
    static var missingStack = false
    static var denied = false
    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func stopLoading() {}
    override func startLoading() {
        let url = request.url!
        let id = url.lastPathComponent
        var body: [String: Any] = [:]
        let code = Fixture.denied ? 403 : 200
        if !Fixture.denied {
            switch (request.httpMethod!, url.path) {
            case ("GET", "/api/server/version"):
                body = ["major": 4]
            case ("GET", "/api/stacks/s"):
                body = ["id": "s", "primaryAssetId": Fixture.members[0],
                        "assets": Fixture.members.map { ["id": $0] }]
            case ("GET", _) where url.path.hasPrefix("/api/assets/"):
                body = ["id": id, "ownerId": "owner", "stack": NSNull()]
                if Fixture.missingStack { body["stack"] = nil }
                if Fixture.members.contains(id) { body["stack"] = ["id": "s"] }
            case ("POST", "/api/stacks"):
                var payload = request.httpBody ?? Data()
                if let stream = request.httpBodyStream {
                    stream.open()
                    defer { stream.close() }
                    var bytes = [UInt8](repeating: 0, count: 512)
                    while true {
                        let n = stream.read(&bytes, maxLength: 512)
                        precondition(n >= 0)
                        if n == 0 { break }
                        payload.append(contentsOf: bytes.prefix(n))
                    }
                }
                let data = try! JSONDecoder().decode([String: [String]].self, from: payload)
                let pair = data["assetIds"]!
                precondition(pair == (Fixture.writes == 0 ? ["first", "original"] : ["second", "first"]))
                Fixture.members = pair + Fixture.members.filter { !pair.contains($0) }
                Fixture.writes += 1
                body = ["id": "s"]
            default: fatalError("Unexpected stack request")
            }
        }
        let response = HTTPURLResponse(url: url, statusCode: code, httpVersion: nil, headerFields: nil)!
        client!.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client!.urlProtocol(self, didLoad: try! JSONSerialization.data(withJSONObject: body))
        client!.urlProtocolDidFinishLoading(self)
    }
}

@main
struct CheckStacks {
    static func main() async throws {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [Fixture.self]
        let client = ImmichClient(serverURL: URL(string: "https://\(UUID().uuidString).invalid")!,
                                  apiKey: "fixture", session: URLSession(configuration: config))
        let source = UUID().uuidString
        func run(_ edit: String) async throws -> Bool {
            try await client.stackPhoto(source: source, original: "original", edit: edit)
        }
        Fixture.missingStack = true
        do {
            _ = try await run("first")
            fatalError("Missing stack information must not allow a write")
        } catch { precondition(Fixture.writes == 0) }
        Fixture.missingStack = false
        do {
            _ = try await client.stackPhoto(source: source, original: "original", edit: "first", motion: "mov")
            fatalError("Missing Live Photo pairing must not allow a write")
        } catch { precondition(Fixture.writes == 0) }
        let first = try await run("first")
        let same = try await run("first")
        do {
            _ = try await client.stackPhoto(source: "different", original: "original", edit: "second")
            fatalError("Merged unrelated edits")
        } catch { precondition(Fixture.writes == 1) }
        let second = try await run("second")
        precondition(first && !same && second && Fixture.members == ["second", "first", "original"])
        Fixture.members.append("manual")
        do {
            _ = try await run("third")
            fatalError("Manual stack changed")
        } catch { precondition(Fixture.writes == 2) }
        Fixture.members.removeAll()
        do {
            _ = try await run("second")
            fatalError("Recreated a manually removed stack")
        } catch { precondition(Fixture.writes == 2) }
        Fixture.denied = true
        do {
            _ = try await run("third")
            fatalError("Permission failure ignored")
        } catch { precondition((error as NSError).code == 403) }
        print("Stack API fixture passed")
    }
}
