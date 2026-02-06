//
//  NaiVaultApp.swift
//  NaiVault
//
//  Created by Rama Adi Nugraha on 04/02/26.
//

import SwiftUI

@main
struct NaiVaultApp: App {
    @State private var store = VaultStore()

    var body: some Scene {
        WindowGroup(id: "main") {
            ContentView()
                .environment(store)
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentSize)
        
        WindowGroup(id: "createVault") {
            CreateVaultView(store: store, isPresented: .constant(true))
                .environment(store)
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentSize)
        .defaultWindowPlacement { content, context in
            let size = CGSize(width: 520, height: 580)
            let displayBounds = context.defaultDisplay.visibleRect
            let position = CGPoint(
                x: displayBounds.midX - size.width / 2,
                y: displayBounds.midY - size.height / 2
            )
            return WindowPlacement(position, size: size)
        }
        
        WindowGroup(id: "unlockVault") {
            UnlockVaultView(store: store, isPresented: .constant(true))
                .environment(store)
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentSize)
        .defaultWindowPlacement { content, context in
            let size = CGSize(width: 520, height: 620)
            let displayBounds = context.defaultDisplay.visibleRect
            let position = CGPoint(
                x: displayBounds.midX - size.width / 2,
                y: displayBounds.midY - size.height / 2
            )
            return WindowPlacement(position, size: size)
        }
        
        WindowGroup(id: "welcome") {
            WelcomeSheetView(onContinue: {})
                .environment(store)
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentSize)
        .defaultWindowPlacement { content, context in
            let size = CGSize(width: 640, height: 680)
            let displayBounds = context.defaultDisplay.visibleRect
            let position = CGPoint(
                x: displayBounds.midX - size.width / 2,
                y: displayBounds.midY - size.height / 2
            )
            return WindowPlacement(position, size: size)
        }
    }
}
