import Foundation

@MainActor
final class MessageService {
    private let client: APIClient

    init(client: APIClient) {
        self.client = client
    }

    func conversations() async throws -> [ChatThread] {
        let list: [ConversationDTO] = try await client.get("/messages/conversations")
        return list.map(MessageMapper.mapThread)
    }

    func messages(with userId: String, myUserId: String, page: Int = 1) async throws -> [ChatBubbleKind] {
        let list: [MessageDTO] = try await client.get(
            "/messages/\(userId)",
            query: [URLQueryItem(name: "page", value: String(page))]
        )
        return list.map { MessageMapper.mapBubble($0, myUserId: myUserId) }
    }

    func send(toUserId: String, content: String) async throws -> MessageDTO {
        try await client.post("/messages/send", body: SendMessageBody(toUserId: toUserId, content: content))
    }

    func unreadCount() async throws -> Int {
        let dto: UnreadCountDTO = try await client.get("/messages/unread-count")
        return dto.count
    }
}

enum MessageMapper {
    static func mapThread(_ dto: ConversationDTO) -> ChatThread {
        let preview = dto.lastMessage?.content ?? ""
        return ChatThread(
            id: dto.user.id,
            peer: AppUser(
                id: dto.user.id,
                name: dto.user.nickname ?? "用户",
                creditScore: dto.user.creditScore ?? 60,
                completedOrders: dto.user.completedOrders ?? 0,
                goodRate: 0
            ),
            preview: preview,
            timeText: APIDate.relativeOrTime(dto.lastMessage?.createdAt),
            unreadCount: dto.unreadCount ?? 0,
            relatedDemandTitle: nil,
            isCommunicating: false,
            isSystem: false,
            remainingCommText: nil
        )
    }

    static func mapBubble(_ dto: MessageDTO, myUserId: String?) -> ChatBubbleKind {
        if dto.type == "SYSTEM" {
            return .system(dto.content)
        }
        let isMine: Bool
        if let myUserId {
            isMine = dto.fromUserId == myUserId
        } else {
            isMine = false
        }
        return .text(dto.content, isMine: isMine)
    }
}
