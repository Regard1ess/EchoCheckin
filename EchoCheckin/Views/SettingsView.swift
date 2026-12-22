import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var viewModel: AppViewModel
    @Environment(\.dismiss) private var dismiss
    @AppStorage("serverURL") private var serverURL = APIClient.defaultBaseURL

    var body: some View {
        NavigationStack {
            Form {
                Section("账号信息") {
                    LabeledContent("当前学号", value: viewModel.username)
                }

                Section("服务器配置") {
                    TextField("Echo Server 地址", text: $serverURL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .keyboardType(.URL)
                }

                Section {
                    Button("退出登录", role: .destructive) {
                        viewModel.logout()
                        dismiss()
                    }
                }
            }
            .navigationTitle("设置")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") { dismiss() }
                }
            }
        }
    }
}
