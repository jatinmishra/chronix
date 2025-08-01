//
//  KeychainService.swift
//  Chronix
//
//  Created by Jatin on 31/07/25.
//

import Foundation
import Security

/// A service for securely storing and retrieving data from the Keychain.
public class KeychainService {
    public static let shared = KeychainService()
    private let service = "com.chronix.app"

    private init() {}

    public func saveToken(_ token: String) {
        save(token.data(using: .utf8)!, for: "jwt-token")
    }

    public func getToken() -> String? {
        guard let data = retrieve(for: "jwt-token") else { return nil }
        return String(data: data, encoding: .utf8)
    }

    public func deleteToken() {
        delete(for: "jwt-token")
    }

    // MARK: - Private Generic Helpers
    
    private func save(_ data: Data, for account: String) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecValueData as String: data
        ]
        
        SecItemDelete(query as CFDictionary) // Delete any existing item
        SecItemAdd(query as CFDictionary, nil) // Add the new item
    }

    private func retrieve(for account: String) -> Data? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: kCFBooleanTrue!,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        
        var dataTypeRef: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &dataTypeRef)
        
        return status == errSecSuccess ? dataTypeRef as? Data : nil
    }

    private func delete(for account: String) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        SecItemDelete(query as CFDictionary)
    }
}
