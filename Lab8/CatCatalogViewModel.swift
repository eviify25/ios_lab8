import Combine
import Foundation

enum CatalogLoad<Value> {
    case idle
    case loading
    case loaded([Value])
    case failed(String)
}

@MainActor
final class CatCatalogViewModel: ObservableObject {
    @Published private(set) var gallery: CatalogLoad<CatPhoto> = .idle
    @Published private(set) var breedList: CatalogLoad<CatBreed> = .idle
    @Published private(set) var galleryRequestID = 0
    @Published private(set) var breedsRequestID = 0

    private let api = CatAPI()
    private let keyStore = CatAPIKeyStore()
    private var apiKey: String?

    init() {
        apiKey = keyStore.read()
    }

    var hasAPIKey: Bool { apiKey != nil }

    func saveAPIKey(_ input: String) throws {
        let key = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !key.isEmpty, !key.contains(where: \.isWhitespace) else {
            throw CatAPIKeyStore.KeyError.invalidFormat
        }

        try keyStore.save(key)
        apiKey = key
        retryBreeds()
    }

    func refreshGallery() {
        gallery = .idle
        galleryRequestID += 1
    }

    func retryBreeds() {
        breedList = .idle
        breedsRequestID += 1
    }

    func loadGallery() async {
        if case .loaded = gallery { return }
        gallery = .loading
        do {
            let photos = try await api.photos()
            try Task.checkCancellation()
            gallery = .loaded(photos)
        } catch {
            guard !Task.isCancelled else { return }
            gallery = .failed(message(for: error))
        }
    }

    func loadBreeds() async {
        guard let apiKey else { return }
        if case .loaded = breedList { return }
        breedList = .loading
        do {
            let breeds = try await api.breeds(apiKey: apiKey)
            try Task.checkCancellation()
            guard apiKey == self.apiKey else { return }
            breedList = .loaded(breeds.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending })
        } catch {
            guard !Task.isCancelled, apiKey == self.apiKey else { return }
            breedList = .failed(message(for: error))
        }
    }

    func photoURL(for breedID: String) async -> URL? {
        guard let apiKey else { return nil }
        return try? await api.photoURL(breedID: breedID, apiKey: apiKey)
    }

    func matchingBreeds(_ breeds: [CatBreed], query: String) -> [CatBreed] {
        let query = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return breeds }
        return breeds.filter { $0.name.localizedCaseInsensitiveContains(query) }
    }

    private func message(for error: Error) -> String {
        if let apiError = error as? CatAPIError {
            return apiError.localizedDescription
        }
        return String(localized: "Перевірте підключення до інтернету та спробуйте ще раз.")
    }
}
