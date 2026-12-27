//
//  Lab8Tests.swift
//  Lab8Tests
//
//  Created by User on 19.12.2025.
//

import Foundation
import Testing
@testable import Lab8

struct Lab8Tests {

    @Test func appBundleIncludesUkrainianAndEnglish() {
        let localizations = Set(Bundle.main.localizations)
        #expect(localizations.contains("uk"))
        #expect(localizations.contains("en"))
    }

    @Test func decodesGalleryFromPublicResponse() throws {
        let json = """
        [{"id":"sample","url":"https://cdn2.thecatapi.com/images/sample.jpg","width":400,"height":300}]
        """
        let photos = try JSONDecoder().decode([CatPhoto].self, from: Data(json.utf8))

        #expect(photos.count == 1)
        #expect(photos.first?.id == "sample")
        #expect(photos.first?.url.host == "cdn2.thecatapi.com")
    }

    @Test func decodesBreedsWithAndWithoutOptionalFields() throws {
        let json = """
        [
          {"id":"abys","name":"Abyssinian","origin":"Egypt","life_span":"14 - 15",
           "image":{"url":"https://cdn2.thecatapi.com/images/abys.jpg"}},
          {"id":"sample","name":"Sample Breed"}
        ]
        """
        let breeds = try JSONDecoder().decode([CatBreed].self, from: Data(json.utf8))

        #expect(breeds.first?.lifeSpan == "14 - 15")
        #expect(breeds.first?.image?.url?.path == "/images/abys.jpg")
        #expect(breeds.last?.origin == nil)
        #expect(breeds.last?.image == nil)
    }
}
