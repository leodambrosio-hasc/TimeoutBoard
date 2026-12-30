import SwiftUI

struct RootTabView: View {
    @State private var selectedTab: AppTab = .timeout

    enum AppTab: Hashable {
        case timeout
        case playbook
        case practice
    }

    var body: some View {
        TabView(selection: $selectedTab) {
            TimeoutBoardView()
                .tabItem {
                    Label("Timeout", systemImage: "sportscourt.fill")
                }
                .tag(AppTab.timeout)

            PlaybookListView()
                .tabItem {
                    Label("Playbook", systemImage: "book.pages.fill")
                }
                .tag(AppTab.playbook)

            PracticeListView()
                .tabItem {
                    Label("Practice", systemImage: "list.bullet.clipboard.fill")
                }
                .tag(AppTab.practice)
        }
    }
}
