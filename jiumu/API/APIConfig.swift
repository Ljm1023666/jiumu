import Foundation

enum APIConfig {
    /// 所有客户端共用的 Ninewood 云端 API。Debug 不得降级到本地假数据或公网 IP 明文 HTTP。
    static let productionBaseURL = URL(string: "https://tothetomorrow.com/api")!

    static var baseURL: URL {
        if let override = ProcessInfo.processInfo.environment["JIUMU_API_BASE"],
           let url = URL(string: override),
           url.scheme == "https" {
            return url
        }
        return productionBaseURL
    }

    static var socketBaseURL: URL {
        if let override = ProcessInfo.processInfo.environment["JIUMU_SOCKET_BASE"],
           let url = URL(string: override),
           url.scheme == "https" {
            return url
        }
        return baseURL.deletingLastPathComponent()
    }

    static let requestTimeout: TimeInterval = 15
}
