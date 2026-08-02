//
//  Radio_Tele_Ole_HaitiApp.swift
//  Radio Tele Ole Haiti
//
//  Created by Kengsley on 11/16/25.
//

import SwiftUI
import SwiftData

@main
struct Radio_Tele_Ole_HaitiApp: App {
    var sharedModelContainer: ModelContainer

    init() {
        // Ensure Application Support directory exists before creating the ModelContainer.
        // SwiftData will try to create its SQLite store under Application Support, and
        // creating the directory ahead of time avoids "Failed to create file; code = 2" errors
        // seen on the simulator where the path may not yet exist at the time this code runs.
        let fileManager = FileManager.default
        if let appSupportURL = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first {
            do {
                try fileManager.createDirectory(at: appSupportURL, withIntermediateDirectories: true, attributes: nil)
            } catch {
                // If directory creation fails, surface a readable error.
                fatalError("Failed to create Application Support directory: \(error)")
            }
        }

        let schema = Schema([
            Item.self,
        ])
        let modelConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)

        do {
            sharedModelContainer = try ModelContainer(for: schema, configurations: [modelConfiguration])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            SplashScreenView()
        }
        .modelContainer(sharedModelContainer)
    }
}
