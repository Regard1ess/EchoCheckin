import Foundation

enum APIError: LocalizedError {
    case invalidURL
    case unauthorized
    case serverError(Int, String)
    case decodingError(Error)

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "服务器地址格式不正确"
        case .unauthorized:
            return "登录状态已失效，请重新登录"
        case .serverError(_, let message):
            return message
        case .decodingError(let err):
            return "数据解析失败：\(err.localizedDescription)"
        }
    }
}

actor APIClient {
    static let shared = APIClient()

    static let defaultBaseURL = "https://api.echo-sit.com"

    private let session: URLSession = {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 30
        config.timeoutIntervalForResource = 45
        return URLSession(configuration: config)
    }()

    func baseURL() -> String {
        let saved = UserDefaults.standard.string(forKey: "serverURL")?.trimmingCharacters(in: .whitespacesAndNewlines)
        if let saved, !saved.isEmpty {
            return saved.hasSuffix("/") ? String(saved.dropLast()) : saved
        }
        return Self.defaultBaseURL
    }

    func login(username: String, password: String) async throws -> String {
        let body = try JSONEncoder().encode(LoginRequest(username: username, password: password))
        let response: LoginResponse = try await request(
            path: "/account/login",
            method: "POST",
            body: body,
            token: nil,
            allowRetryOnUnauthorized: false
        )
        return response.token
    }

    func fetchMyActivities(
        token: String,
        pageIndex: Int = 1,
        pageSize: Int = 30,
        forceRefresh: Bool = false
    ) async throws -> ActivityListResponse {
        let query = [
            URLQueryItem(name: "search_range", value: "0"),
            URLQueryItem(name: "page_index", value: String(pageIndex)),
            URLQueryItem(name: "page_size", value: String(pageSize)),
            URLQueryItem(name: "force_refresh_cache", value: forceRefresh ? "true" : "false")
        ]
        return try await request(
            path: "/stumgn/second_class/activity_list",
            method: "GET",
            queryItems: query,
            token: token
        )
    }

    func fetchActivityDetail(
        token: String,
        activityID: String,
        forceRefresh: Bool = false
    ) async throws -> ActivityDetail {
        let query = [
            URLQueryItem(name: "activity_id", value: activityID),
            URLQueryItem(name: "force_refresh_cache", value: forceRefresh ? "true" : "false")
        ]
        return try await request(
            path: "/stumgn/second_class/activity_detail",
            method: "GET",
            queryItems: query,
            token: token
        )
    }

    func fetchActivityStatusNodes(
        token: String,
        activityID: String,
        forceRefresh: Bool = false
    ) async throws -> ActivityStatusNodeResponse {
        let query = [
            URLQueryItem(name: "activity_id", value: activityID),
            URLQueryItem(name: "force_refresh_cache", value: forceRefresh ? "true" : "false")
        ]
        return try await request(
            path: "/stumgn/second_class/activity_status_node",
            method: "GET",
            queryItems: query,
            token: token
        )
    }

    func signIn(token: String, activityID: String) async throws -> SignResponse {
        let query = [URLQueryItem(name: "activity_id", value: activityID)]
        return try await request(
            path: "/stumgn/second_class/sign_in",
            method: "POST",
            queryItems: query,
            token: token
        )
    }

    func signOut(token: String, activityID: String) async throws -> SignResponse {
        let query = [URLQueryItem(name: "activity_id", value: activityID)]
        return try await request(
            path: "/stumgn/second_class/sign_out",
            method: "POST",
            queryItems: query,
            token: token
        )
    }

    // MARK: - Core Request

    private func request<T: Decodable>(
        path: String,
        method: String,
        queryItems: [URLQueryItem]? = nil,
        body: Data? = nil,
        token: String?,
        allowRetryOnUnauthorized: Bool = true
    ) async throws -> T {
        guard var components = URLComponents(string: baseURL() + path) else {
            throw APIError.invalidURL
        }
        if let queryItems, !queryItems.isEmpty {
            components.queryItems = queryItems
        }
        guard let url = components.url else {
            throw APIError.invalidURL
        }

        var req = URLRequest(url: url)
        req.httpMethod = method
        req.setValue("application/json", forHTTPHeaderField: "Accept")
        if let body {
            req.httpBody = body
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }
        if let token {
            req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }

        let (data, response) = try await session.data(for: req)
        guard let httpResp = response as? HTTPURLResponse else {
            throw APIError.serverError(-1, "无效的服务器响应")
        }

        if httpResp.statusCode == 401 {
            if allowRetryOnUnauthorized,
               let username = KeychainHelper.read(for: "username"),
               let password = KeychainHelper.read(for: "password") {
                let newToken = try await login(username: username, password: password)
                KeychainHelper.save(newToken, for: "token")
                return try await request(
                    path: path,
                    method: method,
                    queryItems: queryItems,
                    body: body,
                    token: newToken,
                    allowRetryOnUnauthorized: false
                )
            }
            throw APIError.unauthorized
        }

        guard (200...299).contains(httpResp.statusCode) else {
            if let errBody = try? JSONDecoder().decode(ServerErrorBody.self, from: data) {
                let msg = errBody.detail ?? errBody.message ?? errBody.title ?? "请求失败 (\(httpResp.statusCode))"
                throw APIError.serverError(httpResp.statusCode, msg)
            }
            throw APIError.serverError(httpResp.statusCode, "请求失败 (\(httpResp.statusCode))")
        }

        do {
            return try JSONDecoder().decode(T.self, from: data)
        } catch {
            throw APIError.decodingError(error)
        }
    }
}
