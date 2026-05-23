// JSONLoader.swift
// Loads and decodes a Codable value from a JSON file in the app bundle.
// The JSONLoading protocol allows a mock to be injected in unit tests.

import Foundation

// MARK: - Protocol

protocol JSONLoading {
    func load<T: Decodable>(_ type: T.Type, from filename: String) throws -> T
}

// MARK: - Errors

enum JSONLoaderError: LocalizedError {
    case fileNotFound(String)
    case decodingFailed(String, Error)

    var errorDescription: String? {
        switch self {
        case .fileNotFound(let name):
            return "form.json '\(name)' not found in the app bundle."
        case .decodingFailed(let name, let underlying):
            return "Failed to decode '\(name)': \(underlying.localizedDescription)"
        }
    }
}

// MARK: - Concrete implementation

final class JSONLoader: JSONLoading {

    static let shared = JSONLoader()
    private init() {}

    func load<T: Decodable>(_ type: T.Type, from filename: String) throws -> T {
        guard let url = Bundle.main.url(forResource: filename, withExtension: nil)
                     ?? Bundle.main.url(forResource: filename, withExtension: "json") else {
            throw JSONLoaderError.fileNotFound(filename)
        }

        do {
            let data = try Data(contentsOf: url)
            let decoder = JSONDecoder()
            return try decoder.decode(T.self, from: data)
        } catch let error as JSONLoaderError {
            throw error
        } catch {
            throw JSONLoaderError.decodingFailed(filename, error)
        }
    }
}
