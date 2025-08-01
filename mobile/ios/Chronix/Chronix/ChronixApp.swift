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
    var body: some Scene {
        WindowGroup {
            MainView()
                .environment(\.managedObjectContext, persistenceController.container.viewContext)
        }
    }
}
