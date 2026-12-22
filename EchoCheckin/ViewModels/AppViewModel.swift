import Foundation
import SwiftUI

@MainActor
final class AppViewModel: ObservableObject {
    @Published var isAuthenticated = false
    @Published var username = ""
    @Published var activities: [Activity] = []
    @Published var statesByID: [String: ActivitySummaryState] = [:]
    @Published var isLoadingList = false
    @Published var isLoggingIn = false
    @Published var busyActivityID: String?
    @Published var errorMessage: String?
    @Published var toastMessage: String?

    private let client = APIClient.shared

    func restoreSession() async {
        if let savedUser = KeychainHelper.read(for: "username"),
           let savedToken = KeychainHelper.read(for: "token"),
           !savedToken.isEmpty {
            username = savedUser
            isAuthenticated = true
            await loadActivities(forceRefresh: false)
        }
    }

    func login(username: String, password: String) async {
        let trimmedUser = username.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedUser.isEmpty, !password.isEmpty else {
            errorMessage = "请输入学号和密码"
            return
        }

        isLoggingIn = true
        errorMessage = nil
        defer { isLoggingIn = false }

        do {
            let token = try await client.login(username: trimmedUser, password: password)
            KeychainHelper.save(trimmedUser, for: "username")
            KeychainHelper.save(password, for: "password")
            KeychainHelper.save(token, for: "token")
            self.username = trimmedUser
            self.isAuthenticated = true
            await loadActivities(forceRefresh: false)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func logout() {
        KeychainHelper.delete(for: "token")
        KeychainHelper.delete(for: "password")
        KeychainHelper.delete(for: "username")
        username = ""
        activities = []
        statesByID = [:]
        errorMessage = nil
        toastMessage = nil
        isAuthenticated = false
    }

    func loadActivities(forceRefresh: Bool) async {
        guard let token = KeychainHelper.read(for: "token") else {
            isAuthenticated = false
            return
        }

        isLoadingList = true
        errorMessage = nil
        defer { isLoadingList = false }

        do {
            let listResp = try await client.fetchMyActivities(
                token: token,
                pageIndex: 1,
                pageSize: 30,
                forceRefresh: forceRefresh
            )
            self.activities = listResp.activities

            // 并发拉取最近 15 场活动的状态节点与详情，快速识别可签到/可签退活动
            let targets = Array(listResp.activities.prefix(15))
            await withTaskGroup(of: (String, ActivitySummaryState?).self) { group in
                for activity in targets {
                    group.addTask { [client] in
                        let currentToken = KeychainHelper.read(for: "token") ?? token
                        async let nodesTask = client.fetchActivityStatusNodes(
                            token: currentToken,
                            activityID: activity.id,
                            forceRefresh: forceRefresh
                        )
                        async let detailTask = client.fetchActivityDetail(
                            token: currentToken,
                            activityID: activity.id,
                            forceRefresh: forceRefresh
                        )
                        let nodes = try? await nodesTask
                        let detail = try? await detailTask
                        if nodes == nil && detail == nil {
                            return (activity.id, nil)
                        }
                        return (
                            activity.id,
                            ActivitySummaryState(detail: detail, statusNodes: nodes?.statusNodes ?? [])
                        )
                    }
                }
                for await (id, state) in group {
                    if let state {
                        self.statesByID[id] = state
                    }
                }
            }
        } catch let err as APIError {
            if case .unauthorized = err {
                isAuthenticated = false
            }
            errorMessage = err.localizedDescription
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func refreshActivity(_ activityID: String) async {
        guard let token = KeychainHelper.read(for: "token") else { return }
        async let nodesTask = client.fetchActivityStatusNodes(
            token: token,
            activityID: activityID,
            forceRefresh: true
        )
        async let detailTask = client.fetchActivityDetail(
            token: token,
            activityID: activityID,
            forceRefresh: true
        )
        let nodes = try? await nodesTask
        let detail = try? await detailTask
        if nodes != nil || detail != nil {
            statesByID[activityID] = ActivitySummaryState(
                detail: detail ?? statesByID[activityID]?.detail,
                statusNodes: nodes?.statusNodes ?? statesByID[activityID]?.statusNodes ?? []
            )
        }
    }

    func performSignIn(activityID: String) async {
        await performSignAction(activityID: activityID, isSignOut: false)
    }

    func performSignOut(activityID: String) async {
        await performSignAction(activityID: activityID, isSignOut: true)
    }

    private func performSignAction(activityID: String, isSignOut: Bool) async {
        guard let token = KeychainHelper.read(for: "token") else {
            isAuthenticated = false
            return
        }

        busyActivityID = activityID
        errorMessage = nil
        defer { busyActivityID = nil }

        do {
            let result = isSignOut
                ? try await client.signOut(token: token, activityID: activityID)
                : try await client.signIn(token: token, activityID: activityID)

            let actionName = isSignOut ? "签退" : "签到"
            if result.success {
                toastMessage = result.message.isEmpty ? "\(actionName)成功" : result.message
                await refreshActivity(activityID)
            } else {
                errorMessage = result.message.isEmpty ? "\(actionName)未成功，请确认活动状态" : result.message
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
