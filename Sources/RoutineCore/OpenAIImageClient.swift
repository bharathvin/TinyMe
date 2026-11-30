import Foundation

public enum GenerationProvider: String, CaseIterable, Identifiable, Codable {
    case openAI, local
    public var id: String { rawValue }
    public var title: String { self == .openAI ? "OpenAI · cloud" : "On this Mac · local" }
}

public enum OpenAIImageModel: String, CaseIterable, Identifiable, Codable {
    case sunburst = "gpt-image-2.6-sunburst"
    case flare = "gpt-image-2.6-flare"
    public var id: String { rawValue }
    public var title: String { self == .sunburst ? "Sunburst · detailed edits" : "Flare · faster creation" }
}

public enum OpenAIImageError: LocalizedError, Equatable {
    case missingKey, invalidKey, billing, rateLimit, accessDenied, modelUnavailable, rejected, server, invalidResponse, http(Int)
    public var errorDescription: String? {
        switch self {
        case .missingKey: return "Add your OpenAI API key in Character Studio first."
        case .invalidKey: return "OpenAI didn't accept this API key. Check or replace it in Character Studio."
        case .billing: return "OpenAI reports insufficient API credits or a billing limit. Check your API billing; ChatGPT billing is separate."
        case .rateLimit: return "OpenAI's rate limit was reached. Wait and try again. TinyMe won't retry paid requests automatically."
        case .accessDenied: return "This API project cannot use the selected model. Check model permissions and any required organization verification."
        case .modelUnavailable: return "The selected OpenAI model is unavailable to this project. Try the other model or check your API access."
        case .rejected: return "OpenAI couldn't process this image request. Check the photo and description, then try again."
        case .server: return "OpenAI is temporarily unavailable. Try again later; this request was not retried automatically."
        case .invalidResponse: return "OpenAI didn't return a usable PNG. No character was replaced."
        case .http(let status): return "OpenAI returned an unexpected response (HTTP \(status)). No automatic retry was made."
        }
    }
}

/// Direct, user-owned-key integration. No credential or response-body logging.
public struct OpenAIImageClient {
    private let session: URLSession
    public init(session: URLSession) { self.session = session }

    public func checkAccess(key: String, model: OpenAIImageModel) async throws {
        var request = try authorizedRequest(path: "models/\(model.rawValue)", key: key)
        request.httpMethod = "GET"; request.timeoutInterval = 30
        let (data, response) = try await session.data(for: request)
        try Self.validate(data, response: response)
        guard let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              object["id"] as? String == model.rawValue else { throw OpenAIImageError.invalidResponse }
    }

    public func generate(key: String, model: OpenAIImageModel, prompt: String,
                         referencePNG: Data?, detailed: Bool, sheet: Bool) async throws -> Data {
        var request = try authorizedRequest(path: referencePNG == nil ? "images/generations" : "images/edits", key: key)
        request.httpMethod = "POST"; request.timeoutInterval = 900
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        var body: [String: Any] = ["model": model.rawValue, "prompt": prompt, "n": 1,
            "quality": detailed ? "high" : "medium", "size": sheet ? "1536x1024" : "1024x1024",
            "background": "transparent", "output_format": "png"]
        if let referencePNG {
            guard !referencePNG.isEmpty, referencePNG.count < 15_000_000 else { throw OpenAIImageError.invalidResponse }
            body["images"] = [["image_url": "data:image/png;base64,\(referencePNG.base64EncodedString())"]]
        }
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        let (data, response) = try await session.data(for: request)
        try Self.validate(data, response: response)
        struct Result: Decodable { struct Image: Decodable { let b64_json: String? }; let data: [Image] }
        guard data.count < 100_000_000,
              let result = try? JSONDecoder().decode(Result.self, from: data), result.data.count == 1,
              let encoded = result.data.first?.b64_json, let png = Data(base64Encoded: encoded),
              png.starts(with: [137, 80, 78, 71, 13, 10, 26, 10]) else { throw OpenAIImageError.invalidResponse }
        return png
    }

    private func authorizedRequest(path: String, key: String) throws -> URLRequest {
        let key = key.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !key.isEmpty else { throw OpenAIImageError.missingKey }
        guard key.hasPrefix("sk-"), !key.contains(where: { $0.isWhitespace || $0.isNewline }) else { throw OpenAIImageError.invalidKey }
        var request = URLRequest(url: URL(string: "https://api.openai.com/v1/\(path)")!, cachePolicy: .reloadIgnoringLocalCacheData)
        request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
        return request
    }

    private static func validate(_ data: Data, response: URLResponse) throws {
        guard let response = response as? HTTPURLResponse else { throw OpenAIImageError.invalidResponse }
        guard !(200..<300).contains(response.statusCode) else { return }
        // Read only known error codes; never display arbitrary API text that might echo a photo, prompt or key.
        struct Failure: Decodable { struct Detail: Decodable { let code: String? }; let error: Detail }
        let code = (try? JSONDecoder().decode(Failure.self, from: data))?.error.code
        if ["insufficient_quota", "billing_hard_limit_reached", "billing_not_active"].contains(code ?? "") { throw OpenAIImageError.billing }
        switch response.statusCode {
        case 401: throw OpenAIImageError.invalidKey
        case 403: throw OpenAIImageError.accessDenied
        case 404: throw OpenAIImageError.modelUnavailable
        case 429: throw OpenAIImageError.rateLimit
        case 400, 422: throw OpenAIImageError.rejected
        case 500...599: throw OpenAIImageError.server
        default: throw OpenAIImageError.http(response.statusCode)
        }
    }
}
