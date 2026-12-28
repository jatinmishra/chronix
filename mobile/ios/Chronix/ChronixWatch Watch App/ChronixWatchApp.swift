//
//  ChronixWatchApp.swift
//  ChronixWatch Watch App
//
//  Created by Jatin on 08/09/25.
//

import SwiftUI

@main
struct ChronixWatch_Watch_AppApp: App {
    // Ensure the shared persistence controller is initialized.
    let persistenceController = PersistenceController.shared
    
    // Create an instance of the view model that will provide data to the views.
    @StateObject private var watchDataViewModel = WatchDataViewModel()
    
    init() {
        WatchSync.shared.activate()
    }

    var body: some Scene {
        WindowGroup {
            // Set EventsView as the root view and provide it with the view model
            // and the Core Data managed object context.
            EventsView()
                .environmentObject(watchDataViewModel)
                .environment(\.managedObjectContext, persistenceController.container.viewContext)
        }
    }
}
