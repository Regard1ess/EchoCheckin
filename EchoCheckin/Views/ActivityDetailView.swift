import SwiftUI

struct ActivityDetailView: View {
    @EnvironmentObject private var viewModel: AppViewModel
    let activity: Activity

    private var state: ActivitySummaryState? {
        viewModel.statesByID[activity.id]
    }

    private var isBusy: Bool {
        viewModel.busyActivityID == activity.id
    }

    var body: some View {
        List {
            Section("活动信息") {
                LabeledContent("活动名称", value: activity.name)
                LabeledContent("开始时间", value: activity.startTime)
                LabeledContent("结束时间", value: activity.endTime)
                if let detail = state?.detail {
                    if !detail.location.isEmpty {
                        LabeledContent("地点", value: detail.location)
                    }
                    if !detail.organizer.isEmpty {
                        LabeledContent("主办方", value: detail.organizer)
                    }
                    if !detail.credit.isEmpty {
                        LabeledContent("学分", value: detail.credit)
                    }
                    if let reviewText = detail.reviewStatusText, !reviewText.isEmpty {
                        LabeledContent("审核状态", value: reviewText)
                    }
                }
            }

            Section("流程节点") {
                if let nodes = state?.statusNodes, !nodes.isEmpty {
                    ForEach(nodes) { node in
                        HStack {
                            Image(systemName: node.activated ? "circle.inset.filled" : "circle")
                                .foregroundStyle(node.activated ? Color.green : Color.secondary)

                            VStack(alignment: .leading, spacing: 2) {
                                Text(node.name)
                                    .font(.headline)
                                if !node.startTime.isEmpty || !node.endTime.isEmpty {
                                    Text("\(node.startTime) – \(node.endTime)")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }

                            Spacer()

                            if node.activated {
                                StatusBadge(text: "进行中", color: .green)
                            }
                        }
                    }
                } else {
                    Text("暂无流程节点数据，请下拉刷新")
                        .foregroundStyle(.secondary)
                }
            }

            Section("签到 / 签退操作") {
                Button {
                    Task { await viewModel.performSignIn(activityID: activity.id) }
                } label: {
                    HStack {
                        Label("立即签到", systemImage: "arrow.down.circle.fill")
                        Spacer()
                        if state?.detail?.signInStatus == true {
                            StatusBadge(text: "已签到", color: .blue)
                        }
                    }
                }
                .disabled(isBusy || state?.activeSignInNode == nil || state?.detail?.signInStatus == true)

                Button {
                    Task { await viewModel.performSignOut(activityID: activity.id) }
                } label: {
                    HStack {
                        Label("立即签退", systemImage: "arrow.up.circle.fill")
                        Spacer()
                        if state?.detail?.signOutStatus == true {
                            StatusBadge(text: "已签退", color: .gray)
                        }
                    }
                }
                .tint(.orange)
                .disabled(isBusy || state?.activeSignOutNode == nil || state?.detail?.signOutStatus == true)
            }
        }
        .navigationTitle("活动详情")
        .navigationBarTitleDisplayMode(.inline)
        .refreshable {
            await viewModel.refreshActivity(activity.id)
        }
        .task {
            if state == nil {
                await viewModel.refreshActivity(activity.id)
            }
        }
    }
}
