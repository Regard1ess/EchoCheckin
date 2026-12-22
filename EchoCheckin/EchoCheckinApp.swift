import SwiftUI

@main
struct EchoCheckinApp: App {
    @StateObject private var viewModel = AppViewModel()

    var body: some Scene {
        WindowGroup {
            Group {
                if viewModel.isAuthenticated {
                    ActivityListView()
                } else {
                    LoginView()
                }
            }
            .environmentObject(viewModel)
            .task {
                await viewModel.restoreSession()
            }
        }
    }
}
