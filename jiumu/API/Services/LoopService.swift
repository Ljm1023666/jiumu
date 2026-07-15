import Foundation

@MainActor
final class LoopService {
    private let client: APIClient

    init(client: APIClient) {
        self.client = client
    }

    func recommend(query: String, limit: Int = 10) async throws -> LoopRecommendationResultDTO {
        try await client.get(
            "/loops/recommend",
            query: [
                URLQueryItem(name: "q", value: query),
                URLQueryItem(name: "limit", value: String(limit)),
            ]
        )
    }

    /// 移动端只向人展示地回；天回不对人搜索。
    func recommendEarth(query: String, limit: Int = 10) async throws -> LoopRecommendationResultDTO {
        let result = try await recommend(query: query, limit: limit)
        let earthItems = result.items.filter { $0.loopKind.uppercased() == "EARTH" }
        return LoopRecommendationResultDTO(
            query: result.query,
            items: earthItems,
            humanFallback: earthItems.isEmpty ? result.humanFallback : nil
        )
    }

    func listOfferings(loopKind: String? = nil, query: String? = nil, limit: Int = 20) async throws -> [LoopOfferingItemDTO] {
        var items: [URLQueryItem] = [URLQueryItem(name: "limit", value: String(limit))]
        if let loopKind { items.append(URLQueryItem(name: "loopKind", value: loopKind)) }
        if let query, !query.isEmpty { items.append(URLQueryItem(name: "q", value: query)) }
        return try await client.get("/loops/offerings", query: items)
    }

    func getOffering(id: String) async throws -> LoopOfferingItemDTO {
        try await client.get("/loops/offerings/\(id)")
    }

    func runOffering(id: String, demandId: String? = nil, input: [String: String] = [:]) async throws -> LoopRunOfferingResultDTO {
        struct Body: Encodable {
            let demandId: String?
            let input: [String: String]?
        }
        return try await client.post(
            "/loops/offerings/\(id)/run",
            body: Body(demandId: demandId, input: input.isEmpty ? nil : input)
        )
    }

    func getRun(id: String) async throws -> LoopRunDetailDTO {
        try await client.get("/loops/runs/\(id)")
    }

    func myRuns(kind: String? = nil, limit: Int = 20) async throws -> MyLoopsResultDTO {
        var query = [URLQueryItem(name: "limit", value: String(limit))]
        if let kind { query.append(URLQueryItem(name: "kind", value: kind)) }
        return try await client.get("/loops/runs/mine", query: query)
    }

    func heavenCapabilities() async throws -> [HeavenCapabilityDTO] {
        try await client.get("/loops/capabilities")
    }
}
