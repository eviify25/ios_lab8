import SwiftUI

struct CatAPIKeyView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var key = ""
    @State private var errorMessage: String?

    let save: (String) throws -> Void

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    SecureField("Ключ The Cat API", text: $key)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .submitLabel(.done)
                        .onSubmit(saveKey)
                        // The API key is entered in left-to-right order in either layout.
                        .environment(\.layoutDirection, .leftToRight)

                    Button("Зберегти ключ", action: saveKey)
                        .disabled(key.isEmpty)
                } footer: {
                    if let errorMessage {
                        Text(errorMessage).foregroundStyle(.red)
                    }
                }

                if let url = URL(string: "https://docs.thecatapi.com/docs/authorization") {
                    Link("Як отримати ключ The Cat API", destination: url)
                }
            }
            .navigationTitle("Ключ API")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Закрити") { dismiss() }
                }
            }
        }
    }

    private func saveKey() {
        do {
            try save(key)
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
