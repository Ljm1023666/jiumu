import Foundation

// MARK: - Envelope

struct APIEnvelope<T: Decodable>: Decodable {
    let code: Int
    let message: String
    let data: T?
    let timestamp: Int64?
    let requestId: String?
}

struct APIErrorEnvelope: Decodable {
    let code: Int?
    let error: String?
    let message: String?
    let timestamp: Int64?
    let requestId: String?
}

struct PaginatedItems<T: Decodable>: Decodable {
    let items: [T]
    let page: Int
    let limit: Int?
    let total: Int
    let totalPages: Int
}

/// 兼容服务端金额既可能是 JSON number 也可能是十进制字符串。
/// 资金字段解析失败必须暴露契约错误，不能伪装为真实的 0。
struct FlexibleDecimal: Decodable, Hashable {
    let value: Decimal

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let d = try? container.decode(Decimal.self) {
            value = d
        } else if let s = try? container.decode(String.self), let d = Decimal(string: s) {
            value = d
        } else {
            throw DecodingError.dataCorruptedError(
                in: container,
                debugDescription: "金额必须是有效的十进制数字或十进制字符串"
            )
        }
    }
}

struct SoftUserDTO: Decodable, Hashable {
    let id: String
    let phone: String?
    let nickname: String?
    let avatarUrl: String?
    let creditScore: Int?
    let certificationLevel: String?
    let completedOrders: Int?
    let bio: String?
    let cityCode: String?
    let ipRegion: String?
}

// MARK: - Auth

struct AuthPayloadDTO: Decodable {
    let token: String
    let user: UserDTO
}

struct UserDTO: Decodable, Hashable {
    let id: String
    let phone: String?
    let nickname: String?
    let avatarUrl: String?
    let creditScore: Int?
    let certificationLevel: String?
    let completedOrders: Int?
}

// MARK: - Demand

struct DemandListItemDTO: Decodable {
    let id: String
    let title: String
    let description: String?
    let descriptionPreview: String?
    let expectedOutcome: String?
    let minPrice: FlexibleDecimal?
    let expectedPrice: FlexibleDecimal?
    let applicantCount: Int?
    let maxApplicants: Int?
    let tagName: String?
    let category: String?
    let serviceType: String?
    let deadlineAt: String?
    let expireAt: String?
    let createdAt: String?
    let distance: Double?
    let distanceKm: Double?
    let status: String?
    let isCertifiedOnly: Bool?
    let tags: [String]?
    let user: SoftUserDTO?
}

struct DemandsSearchResult: Decodable {
    let demands: [DemandListItemDTO]
    let total: Int
    let page: Int
    let limit: Int
    let totalPages: Int
}

struct DemandDetailDTO: Decodable {
    let id: String
    let title: String
    let description: String?
    let expectedOutcome: String?
    let minPrice: FlexibleDecimal?
    let category: String?
    let tagName: String?
    let tags: [String]?
    let serviceType: String?
    let expireAt: String?
    let visibleUntil: String?
    let timeLimit: String?
    let applicantCount: Int?
    let maxApplicants: Int?
    let isCertifiedOnly: Bool?
    let status: String?
    let visibilityWindow: Int?
    let user: SoftUserDTO?
    let isOwner: Bool?
    let hasOrder: Bool?
    let acceptedProviderId: String?
    let applicantsV2: [DemandApplicantDTO]?
}

struct DemandApplicantDTO: Decodable {
    let id: String
    let demandId: String?
    let userId: String
    let message: String?
    let status: String
    let createdAt: String?
    let commStartAt: String?
    let commDeadline: String?
    let user: SoftUserDTO?
}

struct DemandAcceptResultDTO: Decodable {
    let ok: Bool?
    let acceptedUserId: String?
    let orderId: String?
}

struct OperationResultDTO: Decodable {
    let ok: Bool?
    let message: String?
}

struct DemandRequestBody: Encodable {
    let message: String
}

struct DemandApplyBody: Encodable {
    let offerPrice: Double?
    let message: String?
}

// MARK: - Order

struct OrderListResult: Decodable {
    let orders: [OrderDTO]
    let total: Int
    let page: Int
    let totalPages: Int
}

struct OrderDTO: Decodable {
    let id: String
    let demandId: String?
    let status: String
    let agreedPrice: FlexibleDecimal?
    let paidAt: String?
    let completedAt: String?
    let createdAt: String?
    let provider: SoftUserDTO?
    let requester: SoftUserDTO?
    let demand: OrderDemandDTO?
}

struct OrderDemandDTO: Decodable {
    let id: String
    let title: String?
    let description: String?
    let minPrice: FlexibleDecimal?
    let category: String?
    let timeLimit: Int?
}

// MARK: - Message

struct ConversationDTO: Decodable {
    let user: SoftUserDTO
    let lastMessage: MessageDTO?
    let unreadCount: Int?
}

struct MessageDTO: Decodable {
    let id: String
    let fromUserId: String
    let toUserId: String
    let content: String
    let type: String?
    let isRead: Bool?
    let createdAt: String?
    let fromUser: SoftUserDTO?
    let toUser: SoftUserDTO?
}

struct SendMessageBody: Encodable {
    let toUserId: String
    let content: String
}

struct UnreadCountDTO: Decodable {
    let count: Int
}

// MARK: - Wallet

struct WalletSummaryDTO: Decodable {
    let balance: FlexibleDecimal
    let held: FlexibleDecimal
    let monthlyIncome: FlexibleDecimal?
    let monthlyExpense: FlexibleDecimal?
}

struct WalletLedgerItemDTO: Decodable, Identifiable {
    let id: String
    let type: String
    let amount: FlexibleDecimal
    let balanceAfter: FlexibleDecimal?
    let referenceType: String?
    let referenceId: String?
    let memo: String?
    let createdAt: String
}

struct WalletLedgerPageDTO: Decodable {
    let items: [WalletLedgerItemDTO]
    let total: Int
    let page: Int
    let totalPages: Int
}

// MARK: - Loop

struct LoopOfferingItemDTO: Decodable, Identifiable {
    let id: String
    let title: String
    let summary: String?
    let loopKind: String
    let definitionCode: String?
    let definitionName: String?
    let definitionDescription: String?
    let paths: [String]?
    let requiresVerification: Bool?
}

struct LoopRecommendationResultDTO: Decodable {
    let query: String?
    let items: [LoopRecommendationDTO]
    let humanFallback: HumanFallbackDTO?
}

struct LoopRecommendationDTO: Decodable, Identifiable {
    let id: String
    let title: String
    let summary: String?
    let loopKind: String
    let definitionCode: String?
    let definitionName: String?
    let paths: [String]?
    let requiresVerification: Bool?
    let executionMode: String?
}

struct HumanFallbackDTO: Decodable {
    let kind: String?
    let title: String?
    let description: String?
    let paths: [String]?
    let requiresConfirmation: Bool?
}

struct LoopRunDetailDTO: Decodable {
    let id: String
    let loopKind: String
    let status: String
    let demandId: String?
    let orderId: String?
    let startedAt: String?
    let completedAt: String?
    let definition: LoopDefinitionDTO?
    let offering: LoopOfferingBriefDTO?
}

struct LoopDefinitionDTO: Decodable {
    let code: String?
    let name: String?
    let description: String?
    let executionMode: String?
}

struct LoopOfferingBriefDTO: Decodable {
    let id: String
    let title: String?
    let summary: String?
}

struct MyLoopsResultDTO: Decodable {
    let items: [MyLoopItemDTO]
    let summary: MyLoopSummaryDTO?
}

struct MyLoopItemDTO: Decodable, Identifiable {
    let id: String
    let kind: String
    let status: String
    let progress: Double?
    let demandId: String?
    let orderId: String?
    let startedAt: String?
    let completedAt: String?
    let definition: LoopDefinitionDTO?
    let offering: LoopOfferingBriefDTO?
}

struct MyLoopSummaryDTO: Decodable {
    let total: Int?
    let active: Int?
    let succeeded: Int?
    let failed: Int?
    let successRate: Double?
}

struct HeavenCapabilityDTO: Decodable, Identifiable {
    let id: String
    let title: String
    let summary: String?
    let definitionCode: String?
    let status: String?
    let runCount: Int?
    let successCount: Int?
    let failCount: Int?
    let lastRunAt: String?
}

struct LoopRunOfferingResultDTO: Decodable {
    let runId: String?
    let ran: Bool?
    let preview: Bool?
    let code: String?
    let status: String?
}

// MARK: - Service Card / Misc

struct ServiceCardDTO: Decodable, Identifiable {
    let id: String
    let title: String
    let summary: String?
    let description: String?
    let category: String?
    let serviceType: String?
    let status: String?
    let tags: [String]?
    let priceMin: FlexibleDecimal?
    let priceMax: FlexibleDecimal?
    let publisher: SoftUserDTO?
}

struct CaptchaSiteKeyDTO: Decodable {
    let siteKey: String?
}

struct RegionDTO: Decodable, Identifiable {
    let id: Int
    let name: String?
    let parentId: Int?
}

struct TagDTO: Decodable {
    let name: String
    let category: String?
}
