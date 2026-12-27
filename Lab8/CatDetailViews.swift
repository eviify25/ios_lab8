import SwiftUI

struct CatPhotoView: View {
    let url: URL?
    let aspectRatio: CGFloat
    var contentMode: ContentMode = .fill

    var body: some View {
        Rectangle()
            .fill(.orange.opacity(0.12))
            .aspectRatio(aspectRatio, contentMode: .fit)
            .overlay {
                if let url {
                    AsyncImage(url: url) { phase in
                        switch phase {
                        case .success(let image):
                            image.resizable().aspectRatio(contentMode: contentMode)
                        case .empty:
                            ProgressView()
                        default:
                            placeholder
                        }
                    }
                } else {
                    placeholder
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private var placeholder: some View {
        Image(systemName: "pawprint")
            .foregroundStyle(.brown)
            .accessibilityLabel("Фото недоступне")
    }
}

struct CatBreedDetailView: View {
    let breed: CatBreed
    let model: CatCatalogViewModel
    @State private var additionalPhotoURL: URL?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                CatPhotoView(url: breed.image?.url ?? additionalPhotoURL, aspectRatio: 4.0 / 3.0)

                if let description = breed.description, !description.isEmpty {
                    Text(description)
                        .font(.body)
                        .multilineTextAlignment(.leading)
                }

                VStack(alignment: .leading, spacing: 12) {
                    fact("Походження", breed.origin)
                    fact("Темперамент", breed.temperament)
                    fact("Тривалість життя", breed.lifeSpan)
                }
                .font(.subheadline)
            }
            .padding(18)
            .frame(maxWidth: 600)
            .frame(maxWidth: .infinity)
        }
        .navigationTitle(breed.name)
        .navigationBarTitleDisplayMode(.inline)
        .task {
            guard breed.image?.url == nil else { return }
            additionalPhotoURL = await model.photoURL(for: breed.id)
        }
    }

    @ViewBuilder private func fact(_ title: LocalizedStringKey, _ value: String?) -> some View {
        if let value, !value.isEmpty {
            LabeledContent {
                Text(value)
                    .multilineTextAlignment(.trailing)
            } label: {
                Text(title)
            }
        }
    }
}
