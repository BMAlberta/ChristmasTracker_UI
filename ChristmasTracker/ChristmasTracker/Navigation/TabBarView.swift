//
//  TabBarView.swift
//  ChristmasTracker
//
//  Created by Brian Alberta on 2/13/26.
//

import SwiftUI

struct TabBarView: View {
    
    @State private var selection: TabSelection = .lists
    
    var body: some View {
        TabView(selection: $selection) {
            // Lists Tab (the dashboard screen)
            DashboardView()
                .tabItem {
                    Label(TabSelection.lists.title, systemImage: TabSelection.lists.icon)
                }
                .tag(TabSelection.lists)
            
            // Stats Tab
            StatsView()
                .tabItem {
                    Label(TabSelection.stats.title, systemImage: TabSelection.stats.icon)
                }
                .tag(TabSelection.stats)
            
            //Profile Tab
            ProfileView()
                .tabItem {
                    Label(TabSelection.profile.title, systemImage: TabSelection.profile.icon)
                }
                .tag(TabSelection.profile)
        }
        // The tab bar minimizes on scroll down (UX1b rule 4).
        .tabBarMinimizeBehavior(.onScrollDown)
    }
}

#Preview {
    TabBarView()
        .environment(\.authenticationService, AuthenticationService(repository: MockAuthenticationRepository(), sessionManager: SessionManager(initialClearables: [])))
}
