import SwiftUI

struct LoginView: View {
    @EnvironmentObject private var viewModel: AppViewModel
    @State private var username = ""
    @State private var password = ""
    @State private var showServerConfig = false
    @AppStorage("serverURL") private var serverURL = APIClient.defaultBaseURL

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                Spacer()

                VStack(spacing: 10) {
                    Image(systemName: "checkmark.seal.fill")
                        .font(.system(size: 56))
                        .foregroundStyle(.tint)

                    Text("EchoCheckin")
                        .font(.largeTitle.bold())

                    Text("上海应用技术大学 · 第二课堂签到签退")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                VStack(spacing: 14) {
                    TextField("学号", text: $username)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .keyboardType(.asciiCapable)
                        .padding()
                        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12))

                    SecureField("统一身份认证密码", text: $password)
                        .padding()
                        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12))

                    if showServerConfig {
                        TextField("服务器地址", text: $serverURL)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .keyboardType(.URL)
                            .padding()
                            .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12))
                    }
                }

                if let error = viewModel.errorMessage {
                    Text(error)
                        .font(.footnote)
                        .foregroundStyle(.red)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                Button {
                    Task {
                        await viewModel.login(username: username, password: password)
                    }
                } label: {
                    Group {
                        if viewModel.isLoggingIn {
                            ProgressView()
                                .tint(.white)
                        } else {
                            Text("登录")
                                .font(.headline)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 50)
                }
                .buttonStyle(.borderedProminent)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .disabled(viewModel.isLoggingIn)

                Button(showServerConfig ? "收起服务器配置" : "自定义服务器地址") {
                    withAnimation {
                        showServerConfig.toggle()
                    }
                }
                .font(.footnote)
                .foregroundStyle(.secondary)

                Spacer()
            }
            .padding(24)
        }
    }
}
