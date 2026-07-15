import Foundation

struct AppUser: Identifiable, Hashable {
    let id: String
    var name: String
    var creditScore: Int
    var completedOrders: Int
    var goodRate: Double
}

struct Demand: Identifiable, Hashable {
    enum State: Hashable {
        case normal
        case urgent
        case full
    }

    let id: String
    var title: String
    var expectedOutcome: String
    var minPrice: Decimal
    var expectedPrice: Decimal?
    var distanceText: String
    var countdownText: String
    var applicantCount: Int
    var applicantLimit: Int
    var tags: [String]
    var state: State
    var publisher: AppUser
    var deadlineText: String
    var isCertifiedOnly: Bool
    var allowNearby: Bool
    var status: DemandStatus = .unknown("UNKNOWN")
    var visibleUntil: Date? = nil
    var isOwner: Bool = false
    var hasRequested: Bool = false
    var hasOrder: Bool = false
}

enum DemandStatus: Hashable {
    case active
    case frozen
    case inProgress
    case completed
    case withdrawn
    case cancelled
    case unknown(String)

    init(rawValue: String?) {
        let raw = rawValue?.uppercased() ?? "UNKNOWN"
        switch raw {
        case "ACTIVE", "PENDING": self = .active
        case "FROZEN": self = .frozen
        case "IN_PROGRESS", "ACCEPTED": self = .inProgress
        case "COMPLETED": self = .completed
        case "WITHDRAWN": self = .withdrawn
        case "CANCELLED": self = .cancelled
        default: self = .unknown(raw)
        }
    }

    var title: String {
        switch self {
        case .active: "公开中"
        case .frozen: "已冻结"
        case .inProgress: "履约中"
        case .completed: "已完成"
        case .withdrawn: "已撤回"
        case .cancelled: "已取消"
        case .unknown: "状态更新中"
        }
    }

    var acceptsRequests: Bool { self == .active }
}

struct DemandApplicant: Identifiable, Hashable {
    let id: String
    let user: AppUser
    let message: String
    let status: String
    let createdAt: Date?
    let communicationDeadline: Date?

    var isActionable: Bool {
        ["PENDING", "COMMUNICATING"].contains(status.uppercased())
    }
}

struct Order: Identifiable, Hashable {
    enum Stage: Int, CaseIterable, Hashable {
        case accepted = 0
        case inProgress
        case waitingReview
        case completed
        case disputed

        var title: String {
            switch self {
            case .accepted: "已接单"
            case .inProgress: "进行中"
            case .waitingReview: "待验收"
            case .completed: "已完成"
            case .disputed: "争议"
            }
        }
    }

    let id: String
    var demand: Demand
    var provider: AppUser
    var stage: Stage
    var submittedAtText: String
    var dealAmount: Decimal
    var escrowAmount: Decimal
    var remainingPay: Decimal
    var serviceFee: Decimal
    var amountHint: String

    var totalDue: Decimal { remainingPay + serviceFee }
}

struct ChatThread: Identifiable, Hashable {
    let id: String
    var peer: AppUser
    var preview: String
    var timeText: String
    var unreadCount: Int
    var relatedDemandTitle: String?
    var isCommunicating: Bool
    var isSystem: Bool
    var remainingCommText: String?
}

enum ChatBubbleKind: Hashable {
    case system(String)
    case time(String)
    case text(String, isMine: Bool)
    case demandCard
}

struct WalletEscrowItem: Identifiable, Hashable {
    let id: String
    var title: String
    var amount: Decimal
    var statusText: String
    var isFrozen: Bool
}

struct WalletTxn: Identifiable, Hashable {
    let id: String
    var title: String
    var timeText: String
    var amount: Decimal
    var isIncome: Bool
    var symbol: String
}

enum MockData {
    static let me = AppUser(
        id: "u-me",
        name: "我",
        creditScore: 800,
        completedOrders: 12,
        goodRate: 0.96
    )

    static let publisher = AppUser(
        id: "u-lin",
        name: "林晓",
        creditScore: 782,
        completedOrders: 28,
        goodRate: 0.97
    )

    static let provider = AppUser(
        id: "u-zhang",
        name: "张师傅",
        creditScore: 860,
        completedOrders: 46,
        goodRate: 0.98
    )

    static let demands: [Demand] = [
        Demand(
            id: "d1",
            title: "今天下午上门修复无法启动的电脑",
            expectedOutcome: "电脑可以正常开机进入系统，保留原有文件，并说明故障原因。",
            minPrice: 200,
            expectedPrice: 500,
            distanceText: "约 1.2 km",
            countdownText: "08:42",
            applicantCount: 3,
            applicantLimit: 10,
            tags: ["电脑维修", "上门服务"],
            state: .normal,
            publisher: publisher,
            deadlineText: "今天 18:00 前",
            isCertifiedOnly: false,
            allowNearby: true
        ),
        Demand(
            id: "d2",
            title: "【急】帮忙取一个重要同城快递",
            expectedOutcome: "文件很紧急，需要半小时内送到科技园B栋前台，越快越好。",
            minPrice: 50,
            expectedPrice: 50,
            distanceText: "约 3.5 km",
            countdownText: "02:16",
            applicantCount: 1,
            applicantLimit: 1,
            tags: ["跑腿", "加急"],
            state: .urgent,
            publisher: publisher,
            deadlineText: "今天 17:00 前",
            isCertifiedOnly: false,
            allowNearby: true
        ),
        Demand(
            id: "d3",
            title: "设计一张品牌宣传海报",
            expectedOutcome: "需要设计一张现代极简风格的海报，尺寸A3，明晚前交初稿。",
            minPrice: 800,
            expectedPrice: 800,
            distanceText: "线上协作",
            countdownText: "—",
            applicantCount: 10,
            applicantLimit: 10,
            tags: ["设计", "线上"],
            state: .full,
            publisher: publisher,
            deadlineText: "明晚前",
            isCertifiedOnly: false,
            allowNearby: false
        ),
    ]

    static let sampleOrder = Order(
        id: "o1",
        demand: demands[0],
        provider: provider,
        stage: .waitingReview,
        submittedAtText: "今天 16:32 提交完成",
        dealAmount: 500,
        escrowAmount: 200,
        remainingPay: 300,
        serviceFee: 25,
        amountHint: "待支付"
    )

    static let orders: [Order] = [
        sampleOrder,
        Order(
            id: "o2",
            demand: Demand(
                id: "d-order-2",
                title: "修电脑",
                expectedOutcome: "电脑正常开机",
                minPrice: 200,
                expectedPrice: 200,
                distanceText: "约 2 km",
                countdownText: "—",
                applicantCount: 1,
                applicantLimit: 5,
                tags: ["电脑维修"],
                state: .normal,
                publisher: publisher,
                deadlineText: "今天 18:00 前",
                isCertifiedOnly: false,
                allowNearby: true
            ),
            provider: AppUser(
                id: "u-li",
                name: "李师傅",
                creditScore: 750,
                completedOrders: 20,
                goodRate: 0.95
            ),
            stage: .inProgress,
            submittedAtText: "今天 18:00 前",
            dealAmount: 200,
            escrowAmount: 200,
            remainingPay: 0,
            serviceFee: 0,
            amountHint: "已托管"
        ),
    ]

    static let threads: [ChatThread] = [
        ChatThread(
            id: "c1",
            peer: provider,
            preview: "我下午三点可以上门，带齐工具",
            timeText: "16:21",
            unreadCount: 2,
            relatedDemandTitle: "关联需求：修电脑",
            isCommunicating: true,
            isSystem: false,
            remainingCommText: "04:30"
        ),
        ChatThread(
            id: "c2",
            peer: publisher,
            preview: "验收标准已同步给你",
            timeText: "昨天",
            unreadCount: 0,
            relatedDemandTitle: "关联需求",
            isCommunicating: false,
            isSystem: false,
            remainingCommText: nil
        ),
        ChatThread(
            id: "c3",
            peer: AppUser(
                id: "u-sys",
                name: "系统通知",
                creditScore: 0,
                completedOrders: 0,
                goodRate: 0
            ),
            preview: "你有一笔托管资金待支付差额",
            timeText: "昨天",
            unreadCount: 0,
            relatedDemandTitle: nil,
            isCommunicating: false,
            isSystem: true,
            remainingCommText: nil
        ),
    ]

    static let chatBubbles: [ChatBubbleKind] = [
        .system("[沟通窗口已开始] 请在有效时间内说明你的方案与时间安排"),
        .time("今天 10:42"),
        .text("我下午三点可以上门，带齐检测工具。", isMine: false),
        .text("好，请按期望效果验收：能正常开机并保留文件。", isMine: true),
        .text("收到，完成后会拍照说明故障原因。", isMine: false),
        .demandCard,
    ]

    static let availableBalance: Decimal = Decimal(string: "1280.50") ?? 1280
    static let escrowTotal: Decimal = 200

    static let escrows: [WalletEscrowItem] = [
        WalletEscrowItem(
            id: "e1",
            title: "今天下午上门修复无法启动的电脑",
            amount: 200,
            statusText: "履约中",
            isFrozen: false
        ),
        WalletEscrowItem(
            id: "e2",
            title: "历史冻结示例",
            amount: 80,
            statusText: "已冻结 · 可退 95%",
            isFrozen: true
        ),
    ]

    static let transactions: [WalletTxn] = [
        WalletTxn(id: "t1", title: "预付托管", timeText: "今天 14:30", amount: 200, isIncome: false, symbol: "yensign.circle"),
        WalletTxn(id: "t2", title: "充值", timeText: "昨天 09:15", amount: 500, isIncome: true, symbol: "wallet.pass"),
        WalletTxn(id: "t3", title: "结算差额", timeText: "周二 18:45", amount: 300, isIncome: false, symbol: "doc.text"),
    ]
}

extension Decimal {
    var pointsText: String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.minimumFractionDigits = 0
        formatter.maximumFractionDigits = 2
        let n = NSDecimalNumber(decimal: self)
        return "\(formatter.string(from: n) ?? n.stringValue) 点"
    }

    var moneyText: String { pointsText }
    var currencyText: String { pointsText }
}
