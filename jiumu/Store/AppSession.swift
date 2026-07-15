import Foundation
import Observation

enum SessionState: Equatable {
    case bootstrapping
    case signedOut
    case signedIn
    case serviceUnavailable(message: String)
}

@Observable
@MainActor
final class AppSession {
    private(set) var state: SessionState = .bootstrapping
    private(set) var phone = ""
    private(set) var currentUser: UserDTO?
    private(set) var backendReachable = false
    private(set) var backendStatusMessage = ""
    private(set) var unreadMessageCount = 0

    let apiClient: APIClient
    let authService: AuthService
    let demandService: DemandService
    let orderService: OrderService
    let messageService: MessageService
    let walletService: WalletService
    let userService: UserService
    let loopService: LoopService
    let serviceCardService: ServiceCardService
    let reviewService: ReviewService
    let regionService: RegionService
    let tagService: TagService
    let certificationService: CertificationService
    let captchaService: CaptchaService

    init() {
        let client = APIClient()
        self.apiClient = client
        self.authService = AuthService(client: client)
        self.demandService = DemandService(client: client)
        self.orderService = OrderService(client: client)
        self.messageService = MessageService(client: client)
        self.walletService = WalletService(client: client)
        self.userService = UserService(client: client)
        self.loopService = LoopService(client: client)
        self.serviceCardService = ServiceCardService(client: client)
        self.reviewService = ReviewService(client: client)
        self.regionService = RegionService(client: client)
        self.tagService = TagService(client: client)
        self.certificationService = CertificationService(client: client)
        self.captchaService = CaptchaService(client: client)
        client.onUnauthorized = { [weak self] in
            self?.handleUnauthorized()
        }
    }

    var currentUserId: String? { currentUser?.id }
    var isLoggedIn: Bool { state == .signedIn }

    func bootstrap() async {
        state = .bootstrapping
        await checkBackend()

        if let token = apiClient.authToken, !token.isEmpty {
            do {
                currentUser = try await authService.fetchCurrentUser()
                phone = currentUser?.phone ?? ""
                state = .signedIn
                await refreshUnread()
            } catch APIError.unauthorized {
                handleUnauthorized()
            } catch {
                currentUser = nil
                state = .serviceUnavailable(message: Self.friendlyBackendMessage(error))
            }
        } else {
            state = .signedOut
        }
    }

    func checkBackend() async {
        do {
            backendReachable = try await apiClient.healthCheck()
            backendStatusMessage = backendReachable ? "已连接云端" : "服务暂不可用"
        } catch {
            backendReachable = false
            backendStatusMessage = Self.friendlyBackendMessage(error)
        }
    }

    private static func friendlyBackendMessage(_ error: Error) -> String {
        if let apiError = error as? APIError {
            return apiError.errorDescription ?? "无法连接服务器"
        }
        if let urlError = error as? URLError {
            switch urlError.code {
            case .secureConnectionFailed, .serverCertificateUntrusted,
                 .serverCertificateHasBadDate, .serverCertificateHasUnknownRoot:
                return "HTTPS 握手失败：请暂时关闭 Clash/VPN，或检查云端 nginx/证书"
            case .cannotConnectToHost, .cannotFindHost, .dnsLookupFailed, .timedOut:
                return "无法访问云端：请检查代理/网络，或确认服务器在线"
            case .notConnectedToInternet:
                return "当前设备没有网络连接"
            default:
                break
            }
        }
        return (error as? LocalizedError)?.errorDescription ?? "无法连接服务器"
    }

    func login(phone: String, password: String) async throws {
        let user = try await authService.login(phone: phone, password: password)
        self.phone = phone
        currentUser = user
        state = .signedIn
        backendReachable = true
        backendStatusMessage = "已连接云端"
        await refreshUnread()
    }

    func logout() async {
        await authService.logout()
        state = .signedOut
        phone = ""
        currentUser = nil
        unreadMessageCount = 0
    }

    func refreshUnread() async {
        guard isLoggedIn else {
            unreadMessageCount = 0
            return
        }
        unreadMessageCount = (try? await messageService.unreadCount()) ?? 0
    }

    func retryBootstrap() async {
        await bootstrap()
    }

    private func handleUnauthorized() {
        apiClient.setAuthToken(nil)
        state = .signedOut
        phone = ""
        currentUser = nil
        unreadMessageCount = 0
    }
}
