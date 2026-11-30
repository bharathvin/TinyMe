import XCTest
@testable import RoutineCore

final class OpenAIImageClientTests: XCTestCase {
    private let key = "sk-test-not-a-real-key-123456789"
    private let png = Data([137, 80, 78, 71, 13, 10, 26, 10, 0])
    private func client() -> OpenAIImageClient {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [ImageMockProtocol.self]
        return OpenAIImageClient(session: URLSession(configuration: configuration))
    }
    override func tearDown() { ImageMockProtocol.handler = nil; super.tearDown() }

    func testAnimalGenerationHasOneImageAndNoPhoto() async throws {
        let png = png
        ImageMockProtocol.handler = { request in
            XCTAssertEqual(request.url?.absoluteString, "https://api.openai.com/v1/images/generations")
            XCTAssertEqual(request.value(forHTTPHeaderField: "Authorization"), "Bearer sk-test-not-a-real-key-123456789")
            XCTAssertEqual(request.httpMethod, "POST")
            let body = try Self.body(request)
            XCTAssertEqual(body["model"] as? String, "gpt-image-2.6-sunburst")
            XCTAssertEqual(body["n"] as? Int, 1)
            XCTAssertEqual(body["quality"] as? String, "high")
            XCTAssertEqual(body["background"] as? String, "transparent")
            XCTAssertEqual(body["output_format"] as? String, "png")
            XCTAssertEqual(body["size"] as? String, "1024x1024")
            XCTAssertNil(body["images"]); XCTAssertNil(body["seed"])
            return (200, try Self.result(png))
        }
        let result = try await client().generate(key: key, model: .sunburst, prompt: "A plush cat", referencePNG: nil, detailed: true, sheet: false)
        XCTAssertEqual(result, png)
    }

    func testReferenceEditUsesPNGAndSheetDimensions() async throws {
        let png = png
        ImageMockProtocol.handler = { request in
            XCTAssertEqual(request.url?.path, "/v1/images/edits")
            let body = try Self.body(request)
            XCTAssertEqual(body["quality"] as? String, "medium")
            XCTAssertEqual(body["size"] as? String, "1536x1024")
            XCTAssertEqual(body["model"] as? String, OpenAIImageModel.flare.rawValue)
            let references = try XCTUnwrap(body["images"] as? [[String: String]])
            XCTAssertEqual(references, [["image_url": "data:image/png;base64,\(png.base64EncodedString())"]])
            return (200, try Self.result(png))
        }
        _ = try await client().generate(key: key, model: .flare, prompt: "Six walking frames", referencePNG: png, detailed: false, sheet: true)
    }

    func testAccessCheckDoesNotGenerateOrSendImages() async throws {
        ImageMockProtocol.handler = { request in
            XCTAssertEqual(request.httpMethod, "GET")
            XCTAssertEqual(request.url?.path, "/v1/models/gpt-image-2.6-sunburst")
            XCTAssertNil(request.httpBody); XCTAssertNil(request.httpBodyStream)
            return (200, Data("{\"id\":\"gpt-image-2.6-sunburst\"}".utf8))
        }
        try await client().checkAccess(key: key, model: .sunburst)
    }

    func testBillingErrorsAreNotRetriedAndDoNotEchoServerText() async throws {
        var requests = 0
        ImageMockProtocol.handler = { _ in
            requests += 1
            return (429, Data("{\"error\":{\"code\":\"insufficient_quota\",\"message\":\"secret prompt and key\"}}".utf8))
        }
        do {
            _ = try await client().generate(key: key, model: .sunburst, prompt: "test", referencePNG: nil, detailed: false, sheet: false)
            XCTFail("Expected billing failure")
        } catch {
            XCTAssertEqual(error as? OpenAIImageError, .billing)
            XCTAssertFalse(error.localizedDescription.contains("secret"))
        }
        XCTAssertEqual(requests, 1)
    }

    func testInvalidKeysFailBeforeNetwork() async throws {
        ImageMockProtocol.handler = { _ in XCTFail("Must not contact API"); return (500, Data()) }
        for key in ["", "not-an-api-key", "sk-test\nInjected-Header: yes"] {
            do { try await client().checkAccess(key: key, model: .sunburst); XCTFail("Expected invalid key") }
            catch { XCTAssertTrue(error is OpenAIImageError) }
        }
    }

    func testAuthenticationAndUnavailableModelHaveActionableErrors() async throws {
        for (status, expected) in [(401, OpenAIImageError.invalidKey), (403, .accessDenied), (404, .modelUnavailable), (429, .rateLimit), (500, .server)] {
            ImageMockProtocol.handler = { _ in (status, Data("{}".utf8)) }
            do { try await client().checkAccess(key: key, model: .sunburst); XCTFail("Expected API error") }
            catch { XCTAssertEqual(error as? OpenAIImageError, expected) }
        }
    }

    func testMalformedImageDoesNotBecomeADraft() async throws {
        ImageMockProtocol.handler = { _ in (200, Data("{\"data\":[{\"b64_json\":\"bm90IGEgcG5n\"}]}".utf8)) }
        do {
            _ = try await client().generate(key: key, model: .sunburst, prompt: "test", referencePNG: nil, detailed: false, sheet: false)
            XCTFail("Expected malformed PNG rejection")
        } catch { XCTAssertEqual(error as? OpenAIImageError, .invalidResponse) }
    }

    func testCancelledRequestDoesNotRetry() async throws {
        var requests = 0
        ImageMockProtocol.handler = { _ in requests += 1; throw URLError(.cancelled) }
        do {
            _ = try await client().generate(key: key, model: .sunburst, prompt: "test", referencePNG: nil, detailed: false, sheet: false)
            XCTFail("Expected cancellation")
        } catch { XCTAssertEqual((error as? URLError)?.code, .cancelled) }
        XCTAssertEqual(requests, 1)
    }

    private static func body(_ request: URLRequest) throws -> [String: Any] {
        var data = request.httpBody ?? Data()
        if let stream = request.httpBodyStream {
            stream.open(); defer { stream.close() }
            var buffer = [UInt8](repeating: 0, count: 4096)
            while stream.hasBytesAvailable {
                let count = stream.read(&buffer, maxLength: buffer.count)
                if count <= 0 { break }; data.append(buffer, count: count)
            }
        }
        return try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
    }
    private static func result(_ png: Data) throws -> Data {
        try JSONSerialization.data(withJSONObject: ["data": [["b64_json": png.base64EncodedString()]]])
    }
}

private final class ImageMockProtocol: URLProtocol {
    static var handler: ((URLRequest) throws -> (Int, Data))?
    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func startLoading() {
        do {
            guard let handler = Self.handler else { throw URLError(.badServerResponse) }
            let (status, data) = try handler(request)
            let response = HTTPURLResponse(url: request.url!, statusCode: status, httpVersion: nil, headerFields: ["Content-Type": "application/json"])!
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data)
            client?.urlProtocolDidFinishLoading(self)
        } catch { client?.urlProtocol(self, didFailWithError: error) }
    }
    override func stopLoading() {}
}
