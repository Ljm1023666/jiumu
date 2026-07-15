import Foundation

@MainActor
final class OrderService {
    private let client: APIClient

    init(client: APIClient) {
        self.client = client
    }

    func list(role: String? = nil, page: Int = 1) async throws -> [Order] {
        var query = [URLQueryItem(name: "page", value: String(page))]
        if let role { query.append(URLQueryItem(name: "role", value: role)) }
        let result: OrderListResult = try await client.get("/orders", query: query)
        return result.orders.map(OrderMapper.map)
    }

    func get(id: String) async throws -> Order {
        let dto: OrderDTO = try await client.get("/orders/\(id)")
        return OrderMapper.map(dto)
    }

    func prepay(id: String) async throws {
        struct OK: Decodable {}
        let _: OK = try await client.post("/orders/\(id)/prepay")
    }

    func complete(id: String) async throws {
        struct OK: Decodable {}
        let _: OK = try await client.post("/orders/\(id)/complete")
    }

    func confirm(id: String) async throws {
        struct OK: Decodable {}
        let _: OK = try await client.post("/orders/\(id)/confirm")
    }

    func dispute(id: String) async throws {
        struct OK: Decodable {}
        let _: OK = try await client.post("/orders/\(id)/dispute")
    }

    func cancel(id: String) async throws {
        struct OK: Decodable {}
        let _: OK = try await client.post("/orders/\(id)/cancel")
    }
}

enum OrderMapper {
    static func map(_ dto: OrderDTO) -> Order {
        let deal = dto.agreedPrice?.value ?? dto.demand?.minPrice?.value ?? 0
        let escrow = dto.demand?.minPrice?.value ?? deal
        let remaining = max(0, deal - escrow)
        let fee = deal * Decimal(string: "0.05")!

        let demandStub = Demand(
            id: dto.demand?.id ?? dto.demandId ?? dto.id,
            title: dto.demand?.title ?? "订单需求",
            expectedOutcome: dto.demand?.description ?? "",
            minPrice: escrow,
            expectedPrice: deal,
            distanceText: "—",
            countdownText: "—",
            applicantCount: 0,
            applicantLimit: 10,
            tags: dto.demand?.category.map { [$0] } ?? [],
            state: .normal,
            publisher: mapUser(dto.requester),
            deadlineText: APIDate.relativeOrTime(dto.createdAt),
            isCertifiedOnly: false,
            allowNearby: true
        )

        return Order(
            id: dto.id,
            demand: demandStub,
            provider: mapUser(dto.provider),
            stage: stage(from: dto.status),
            submittedAtText: APIDate.relativeOrTime(dto.createdAt),
            dealAmount: deal,
            escrowAmount: escrow,
            remainingPay: remaining,
            serviceFee: fee,
            amountHint: dto.status
        )
    }

    private static func mapUser(_ user: SoftUserDTO?) -> AppUser {
        AppUser(
            id: user?.id ?? "unknown",
            name: user?.nickname ?? "用户",
            creditScore: user?.creditScore ?? 60,
            completedOrders: user?.completedOrders ?? 0,
            goodRate: 0
        )
    }

    private static func stage(from status: String) -> Order.Stage {
        switch status.uppercased() {
        case "PENDING": .accepted
        case "IN_PROGRESS": .inProgress
        case "WAITING_REVIEW": .waitingReview
        case "COMPLETED": .completed
        case "DISPUTED": .disputed
        case "CANCELLED", "REFUNDED": .completed
        default: .inProgress
        }
    }
}
