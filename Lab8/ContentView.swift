import SwiftUI

@MainActor
struct ContentView: View {
    @StateObject private var model = CatCatalogViewModel()

    var body: some View {
        TabView {
            CatGalleryView(model: model)
                .tabItem { Label("Фото", systemImage: "photo.on.rectangle") }

            CatBreedsView(model: model)
                .tabItem { Label("Породи", systemImage: "pawprint") }
        }
        .tint(.brown)
    }
}

private struct CatGalleryView: View {
    @ObservedObject var model: CatCatalogViewModel

    var body: some View {
        NavigationStack {
            galleryContent
                .navigationTitle("Фото котів")
                .toolbar {
                    Button(action: model.refreshGallery) {
                        Label("Оновити фото", systemImage: "arrow.clockwise")
                    }
                }
                .task(id: model.galleryRequestID) {
                    await model.loadGallery()
                }
        }
    }

    @ViewBuilder private var galleryContent: some View {
        switch model.gallery {
        case .idle, .loading:
            ProgressView("Завантажую фото…")
        case .failed(let message):
            CatalogErrorView(message: message, retry: model.refreshGallery)
        case .loaded(let photos) where photos.isEmpty:
            ContentUnavailableView("Фото не знайдено", systemImage: "photo")
        case .loaded(let photos):
            ScrollView {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 148), spacing: 12)], spacing: 12) {
                    ForEach(photos) { photo in
                        NavigationLink {
                            ScrollView {
                                CatPhotoView(url: photo.url, aspectRatio: 1, contentMode: .fit)
                                    .frame(maxWidth: 560)
                                    .frame(maxWidth: .infinity)
                                    .padding()
                            }
                            .navigationTitle("Фото кота")
                            .navigationBarTitleDisplayMode(.inline)
                        } label: {
                            CatPhotoView(url: photo.url, aspectRatio: 1)
                                .accessibilityHidden(true)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Відкрити фото кота")
                    }
                }
                .padding(16)
                .frame(maxWidth: 900)
                .frame(maxWidth: .infinity)
            }
        }
    }
}

private struct CatBreedsView: View {
    @ObservedObject var model: CatCatalogViewModel
    @State private var search = ""
    @State private var isKeyEditorPresented = false

    var body: some View {
        NavigationStack {
            breedsContent
                .navigationTitle("Породи котів")
                .toolbar {
                    Button {
                        isKeyEditorPresented = true
                    } label: {
                        Label("Ключ The Cat API", systemImage: "key")
                    }
                }
                .task(id: model.breedsRequestID) {
                    await model.loadBreeds()
                }
                .sheet(isPresented: $isKeyEditorPresented) {
                    CatAPIKeyView(save: model.saveAPIKey)
                }
        }
    }

    @ViewBuilder private var breedsContent: some View {
        if !model.hasAPIKey {
            ContentUnavailableView {
                Label("Потрібен ключ The Cat API", systemImage: "key")
            } description: {
                Text("Додайте ключ, щоб переглядати породи, їх походження та описи.")
            } actions: {
                Button("Ввести ключ") { isKeyEditorPresented = true }
                    .buttonStyle(.borderedProminent)
            }
        } else {
            switch model.breedList {
            case .idle, .loading:
                ProgressView("Завантажую породи…")
            case .failed(let message):
                CatalogErrorView(message: message, retry: model.retryBreeds)
            case .loaded(let breeds):
                breedResults(breeds)
            }
        }
    }

    private func breedResults(_ breeds: [CatBreed]) -> some View {
        let results = model.matchingBreeds(breeds, query: search)

        return List(results) { breed in
            NavigationLink {
                CatBreedDetailView(breed: breed, model: model)
            } label: {
                HStack(spacing: 12) {
                    CatPhotoView(url: breed.image?.url, aspectRatio: 1)
                        .frame(width: 52, height: 52)
                        .accessibilityHidden(true)

                    VStack(alignment: .leading, spacing: 4) {
                        Text(breed.name)
                            .font(.headline)
                        if let origin = breed.origin, !origin.isEmpty {
                            Text(origin)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
        .overlay {
            if breeds.isEmpty {
                ContentUnavailableView("Список порід порожній", systemImage: "pawprint")
            } else if results.isEmpty {
                ContentUnavailableView(
                    "Порід не знайдено",
                    systemImage: "magnifyingglass",
                    description: Text("Спробуйте іншу назву.")
                )
            }
        }
        .searchable(text: $search, prompt: "Назва породи")
    }
}

private struct CatalogErrorView: View {
    let message: String
    let retry: () -> Void

    var body: some View {
        ContentUnavailableView {
            Label("Не вдалося завантажити", systemImage: "exclamationmark.triangle")
        } description: {
            Text(message)
        } actions: {
            Button("Спробувати ще раз", action: retry)
                .buttonStyle(.borderedProminent)
        }
    }
}

#Preview("Українська") {
    ContentView()
        .environment(\.locale, .init(identifier: "uk"))
}

#Preview("English · RTL") {
    ContentView()
        .environment(\.locale, .init(identifier: "en"))
        .environment(\.layoutDirection, .rightToLeft)
}
