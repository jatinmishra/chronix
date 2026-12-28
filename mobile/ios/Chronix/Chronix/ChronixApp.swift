//
//  ChronixApp.swift
//  Chronix
//
//  Created by Jatin on 31/07/25.
//

import SwiftUI

@main
struct ChronixApp: App {
    let persistenceController = PersistenceController.shared
    @StateObject private var dataRepository = ChronixDataRepository()
    init() {
        WatchSync.shared.activate()
    }

    var body: some Scene {
        WindowGroup {
            MainView(dataRepository: dataRepository)
                            .environment(\.managedObjectContext, persistenceController.container.viewContext)
        }
    }
}
