//
//  wa_cameraApp.swift
//  wa-camera
//
//  Created by 小林将也 on 2026/05/09.
//

import SwiftUI
import CoreData

@main
struct wa_cameraApp: App {
    let persistenceController = PersistenceController.shared

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(\.managedObjectContext, persistenceController.container.viewContext)
        }
    }
}
