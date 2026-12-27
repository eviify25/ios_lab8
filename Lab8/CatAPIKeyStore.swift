import Foundation
import Security

struct CatAPIKeyStore {
    enum KeyError: LocalizedError {
        case invalidFormat
        case saveFailed

        var errorDescription: String? {
            switch self {
            case .invalidFormat: return String(localized: "Введіть ключ без пробілів.")
            case .saveFailed: return String(localized: "Не вдалося зберегти ключ на цьому пристрої.")
            }
        }
    }

    private var query: [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: "nltu.university.Lab8.TheCatAPI",
            kSecAttrAccount as String: "api-key"
        ]
    }

    func read() -> String? {
        var request = query
        request[kSecReturnData as String] = true
        request[kSecMatchLimit as String] = kSecMatchLimitOne

        var result: CFTypeRef?
        guard SecItemCopyMatching(request as CFDictionary, &result) == errSecSuccess,
              let data = result as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    func save(_ key: String) throws {
        let data = Data(key.utf8)
        let attributes = [kSecValueData as String: data]
        let status = SecItemUpdate(query as CFDictionary, attributes as CFDictionary)

        if status == errSecItemNotFound {
            var item = query
            item[kSecValueData as String] = data
            item[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
            guard SecItemAdd(item as CFDictionary, nil) == errSecSuccess else { throw KeyError.saveFailed }
        } else if status != errSecSuccess {
            throw KeyError.saveFailed
        }
    }
}
