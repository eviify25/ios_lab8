import Foundation

struct CatPhoto: Decodable, Identifiable, Sendable {
    let id: String
    let url: URL
}

struct CatBreed: Decodable, Identifiable, Sendable {
    struct ReferenceImage: Decodable, Sendable {
        let url: URL?
    }

    let id: String
    let name: String
    let origin: String?
    let temperament: String?
    let lifeSpan: String?
    let description: String?
    let image: ReferenceImage?

    enum CodingKeys: String, CodingKey {
        case id, name, origin, temperament, description, image
        case lifeSpan = "life_span"
    }
}

enum CatAPIError: LocalizedError {
    case authenticationRequired
    case rateLimited
    case httpStatus(Int)
    case invalidResponse

    var errorDescription: String? {
        switch self {
        case .authenticationRequired:
            return String(localized: "The Cat API відхилив ключ. Перевірте його або введіть новий.")
        case .rateLimited:
            return String(localized: "Перевищено ліміт запитів. Спробуйте трохи пізніше.")
        case .httpStatus(let status):
            return String(localized: "Сервер повернув помилку HTTP \(status).")
        case .invalidResponse:
            return String(localized: "Відповідь The Cat API має неочікуваний формат.")
        }
    }
}

struct CatAPI: Sendable {
    func photos() async throws -> [CatPhoto] {
        try await get(
            [CatPhoto].self,
            path: "/v1/images/search",
            query: [
                URLQueryItem(name: "limit", value: "10"),
                URLQueryItem(name: "mime_types", value: "jpg,png")
            ]
        )
    }

    func breeds(apiKey: String) async throws -> [CatBreed] {
        try await get([CatBreed].self, path: "/v1/breeds", apiKey: apiKey)
    }

    func photoURL(breedID: String, apiKey: String) async throws -> URL? {
        let photos = try await get(
            [CatPhoto].self,
            path: "/v1/images/search",
            query: [
                URLQueryItem(name: "breed_ids", value: breedID),
                URLQueryItem(name: "limit", value: "1")
            ],
            apiKey: apiKey
        )
        return photos.first?.url
    }

    private func get<Value: Decodable>(
        _ type: Value.Type,
        path: String,
        query: [URLQueryItem] = [],
        apiKey: String? = nil
    ) async throws -> Value {
        var components = URLComponents()
        components.scheme = "https"
        components.host = "api.thecatapi.com"
        components.path = path
        components.queryItems = query.isEmpty ? nil : query
        guard let url = components.url else { throw CatAPIError.invalidResponse }

        var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 20)
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        if let apiKey {
            request.setValue(apiKey, forHTTPHeaderField: "x-api-key")
        }

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let response = response as? HTTPURLResponse else { throw CatAPIError.invalidResponse }

        switch response.statusCode {
        case 200...299:
            do {
                return try JSONDecoder().decode(type, from: data)
            } catch {
                throw CatAPIError.invalidResponse
            }
        case 401, 403:
            throw CatAPIError.authenticationRequired
        case 429:
            throw CatAPIError.rateLimited
        default:
            throw CatAPIError.httpStatus(response.statusCode)
        }
    }
}
