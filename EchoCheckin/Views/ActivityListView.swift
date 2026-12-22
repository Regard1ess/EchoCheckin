import SwiftUI

enum ActivityFilter: String, CaseIterable, Identifiable {
    case actionable = "可签到/签退"
    case all = "全部已报名"

    var id: String { rawValue }
}

struct ActivityListView: View {
    @EnvironmentObject private var viewModel: AppViewModel
    @State private var filter: ActivityFilter = .actionable
    @State private var showSettings = false

    private var filteredActivities: [Activity] {
        switch filter {
        case .actionable:
            return viewModel.activities.filter { activity in
                viewModel.statesByID[activity.id]?.isActionable == true
            }
        case .all:
            return viewModel.activities
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Picker("筛选", selection: $filter) {
                    ForEach(ActivityFilter.allCases) { item in
                        Text(item.rawValue).tag(item)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)
                .padding(.vertical, 8)

                if viewModel.isLoadingList && viewModel.activities.isEmpty {
                    Spacer()
                    ProgressView("正在加载第二课堂活动...")
                    Spacer()
                } else if filteredActivities.isEmpty {
                    Spacer()
                    VStack(spacing: 12) {
                        Image(systemName: filter == .actionable ? "checkmark.circle" : "tray")
                            .font(.system(size: 42))
                            .foregroundStyle(.secondary)
                        Text(filter == .actionable ? "当前没有待签到或待签退的活动" : "暂无已报名活动")
                            .font(.headline)
                        if filter == .actionable && !viewModel.activities.isEmpty {
                            Button("查看全部 \(viewModel.activities.count) 场已报名活动") {
                                filter = .all
                            }
                            .font(.subheadline)
                        }
                    }
                    .padding()
                    Spacer()
                } else {
                    List(filteredActivities) { activity in
                        NavigationLink(value: activity) {
                            ActivityRowView(
                                activity: activity,
                                state: viewModel.statesByID[activity.id],
                                isBusy: viewModel.busyActivityID == activity.id,
                                onSignIn: {
                                    Task { await viewModel.performSignIn(activityID: activity.id) }
                                },
                                onSignOut: {
                                    Task { await viewModel.performSignOut(activityID: activity.id) }
                                }
                            )
                        }
                    }
                    .listStyle(.insetGrouped)
                    .refreshable {
                        await viewModel.loadActivities(forceRefresh: true)
                    }
                }
            }
            .navigationTitle("EchoCheckin")
            .navigationDestination(for: Activity.self) { activity in
                ActivityDetailView(activity: activity)
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showSettings = true
                    } label: {
                        Image(systemName: "gearshape")
                    }
                }
            }
            .sheet(isPresented: $showSettings) {
                SettingsView()
            }
            .alert("提示", isPresented: Binding(
                get: { viewModel.toastMessage != nil },
                set: { if !$0 { viewModel.toastMessage = nil } }
            )) {
                Button("确定", role: .cancel) {}
            } message: {
                Text(viewModel.toastMessage ?? "")
            }
            .alert("操作失败", isPresented: Binding(
                get: { viewModel.errorMessage != nil },
                set: { if !$0 { viewModel.errorMessage = nil } }
            )) {
                Button("确定", role: .cancel) {}
            } message: {
                Text(viewModel.errorMessage ?? "")
            }
        }
    }
}

private struct ActivityRowView: View {
    let activity: Activity
    let state: ActivitySummaryState?
    let isBusy: Bool
    let onSignIn: () -> Void
    let onSignOut: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(activity.name)
                .font(.headline)
                .lineLimit(2)

            HStack(spacing: 12) {
                Label(activity.startTime, systemImage: "clock")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            if !activity.location.isEmpty {
                Label(activity.location, systemImage: "mappin.and.ellipse")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            if let state {
                HStack(spacing: 8) {
                    if let signInNode = state.activeSignInNode {
                        StatusBadge(
                            text: state.detail?.signInStatus == true ? "已签到" : "可签到",
                            color: state.detail?.signInStatus == true ? .blue : .green
                        )
                        if state.detail?.signInStatus != true {
                            Button("签到", action: onSignIn)
                                .buttonStyle(.borderedProminent)
                                .controlSize(.small)
                                .tint(.green)
                                .disabled(isBusy)
                        }
                        let _ = signInNode
                    }

                    if let signOutNode = state.activeSignOutNode {
                        StatusBadge(
                            text: state.detail?.signOutStatus == true ? "已签退" : "可签退",
                            color: state.detail?.signOutStatus == true ? .gray : .orange
                        )
                        if state.detail?.signOutStatus != true {
                            Button("签退", action: onSignOut)
                                .buttonStyle(.borderedProminent)
                                .controlSize(.small)
                                .tint(.orange)
                                .disabled(isBusy)
                        }
                        let _ = signOutNode
                    }

                    if !state.isActionable {
                        if state.detail?.signOutStatus == true {
                            StatusBadge(text: "已签退", color: .gray)
                        } else if state.detail?.signInStatus == true {
                            StatusBadge(text: "已签到", color: .blue)
                        } else {
                            StatusBadge(text: "未在签到/签退窗口", color: .secondary)
                        }
                    }

                    if isBusy {
                        ProgressView()
                            .controlSize(.small)
                    }
                }
                .padding(.top, 2)
            }
        }
        .padding(.vertical, 4)
    }
}

struct StatusBadge: View {
    let text: String
    let color: Color

    var body: some View {
        Text(text)
            .font(.caption2.weight(.semibold))
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(color.opacity(0.15), in: Capsule())
            .foregroundStyle(color)
    }
}
