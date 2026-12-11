//
//  AudioDecibelsMacApp.swift
//  AudioDecibelsMac
//
//  Created by Juan Camilo Marin Ochoa on 21/07/24.
//

import SwiftUI

@main
struct AudioDecibelsMacApp: App {
    var body: some Scene {
        Window("Decibel Meter", id: "main") {
            ContentView()
        }
        .windowResizability(.contentMinSize)
        .defaultSize(width: 460, height: 860)
        .commands {
            CommandGroup(replacing: .newItem) { }
        }
    }
}
