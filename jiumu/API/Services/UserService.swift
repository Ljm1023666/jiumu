import Foundation

@MainActor
final class UserService {
    private let client: APIClient

    init(client: APIClient) {
        self.client = client
    }

    func me() async throws -> SoftUserDTO {
        try await client.get("/users/me")
    }

    func get(id: String) async throws -> SoftUserDTO {
        try await client.get("/users/\(id)")
    }

    func search(keyword: String) async throws -> [SoftUserDTO] {
        try await client.get("/users/search", query: [URLQueryItem(name: "keyword", value: keyword)])
    }

    func follow(id: String) async throws {
        struct OK: Decodable {}
        let _: OK = try await client.post("/users/\(id)/follow")
    }

    func unfollow(id: String) async throws {
        struct OK: Decodable {}
        let _: OK = try await client.delete("/users/\(id)/follow")
    }

    func toggleFavorite(demandId: String) async throws {
        struct OK: Decodable {}
        let _: OK = try await client.post("/users/favorites/\(demandId)")
    }

    func favorites(page: Int = 1) async throws -> DemandsSearchResult {
        try await client.get(
            "/users/favorites",
            query: [URLQueryItem(name: "page", value: String(page))]
        )
    }
}
