import Foundation

// MARK: - Auth

struct LoginRequest: Encodable {
    let type: String = "sso"
    let username: String
    let password: String
}

struct LoginResponse: Decodable {
    let token: String
}

// MARK: - Activity List

struct ActivityListResponse: Decodable {
    let currentPage: Int
    let maxPage: Int
    let pageSize: Int
    let totalCount: Int
    let activities: [Activity]

    enum CodingKeys: String, CodingKey {
        case currentPage = "current_page"
        case maxPage = "max_page"
        case pageSize = "page_size"
        case totalCount = "total_count"
        case activities
    }
}

struct Activity: Decodable, Identifiable, Hashable {
    let id: String
    let name: String
    let type: String
    let description: String
    let location: String
    let createTime: String
    let startTime: String
    let endTime: String
    let canApply: Bool
    let applied: Bool
    let applyStatus: String?

    enum CodingKeys: String, CodingKey {
        case id, name, type, description, location
        case createTime = "create_time"
        case startTime = "start_time"
        case endTime = "end_time"
        case canApply = "can_apply"
        case applied
        case applyStatus = "apply_status"
    }
}

// MARK: - Activity Status Nodes

struct ActivityStatusNodeResponse: Decodable {
    let statusNodeCount: Int
    let statusNodes: [StatusNode]

    enum CodingKeys: String, CodingKey {
        case statusNodeCount = "status_node_count"
        case statusNodes = "status_nodes"
    }
}

struct StatusNode: Decodable, Identifiable, Hashable {
    let id: String
    let name: String
    let startTime: String
    let endTime: String
    let activated: Bool

    enum CodingKeys: String, CodingKey {
        case id, name, activated
        case startTime = "start_time"
        case endTime = "end_time"
    }
}

// MARK: - Activity Detail

struct ActivityDetail: Decodable {
    let id: String
    let name: String
    let credit: String
    let year: String
    let semester: String
    let organizer: String
    let description: String
    let type: String
    let relatedProject: String
    let manager: String
    let contactInfo: String
    let duration: String
    let startTime: String
    let endTime: String
    let location: String
    let canAutoSignIn: Bool
    let signInStatus: Bool
    let signOutStatus: Bool
    let reviewStatus: String?
    let reviewStatusText: String?

    enum CodingKeys: String, CodingKey {
        case id, name, credit, year, semester, organizer, description, type
        case relatedProject = "related_project"
        case manager
        case contactInfo = "contact_info"
        case duration
        case startTime = "start_time"
        case endTime = "end_time"
        case location
        case canAutoSignIn = "can_auto_sign_in"
        case signInStatus = "sign_in_status"
        case signOutStatus = "sign_out_status"
        case reviewStatus = "review_status"
        case reviewStatusText = "review_status_text"
    }
}

// MARK: - Sign In / Sign Out

struct SignResponse: Decodable {
    let success: Bool
    let message: String
}

// MARK: - Combined UI State

struct ActivitySummaryState {
    var detail: ActivityDetail?
    var statusNodes: [StatusNode] = []

    var activeSignInNode: StatusNode? {
        statusNodes.first { $0.activated && $0.name == "签到" }
    }

    var activeSignOutNode: StatusNode? {
        statusNodes.first { $0.activated && $0.name == "签退" }
    }

    var isActionable: Bool {
        activeSignInNode != nil || activeSignOutNode != nil
    }
}

// MARK: - API Error

struct ServerErrorBody: Decodable {
    let detail: String?
    let title: String?
    let message: String?
    let status: Int?
}
