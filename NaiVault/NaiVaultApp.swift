//
//  NaiVaultApp.swift
//  NaiVault
//
//  Created by Rama Adi Nugraha on 04/02/26.
//

import AppKit
import SwiftUI

@main
struct NaiVaultApp: App {
    @State private var store = VaultStore()

    var body: some Scene {
        WindowGroup(id: "main") {
            ContentView()
                .environment(store)
                .initialWindowSizeAndCenter(CGSize(width: 800, height: 600))
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentSize)

        WindowGroup(id: "welcome") {
            WelcomeSheetView(onContinue: {})
                .environment(store)
                .initialWindowSizeAndCenter(CGSize(width: 640, height: 680))
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentSize)
    }
}

private struct WindowAccessor: NSViewRepresentable {
    var callback: (NSWindow?) -> Void

    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        DispatchQueue.main.async { callback(view.window) }
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        DispatchQueue.main.async { callback(nsView.window) }
    }
}

private struct InitialWindowSizeAndCenter: ViewModifier {
    let size: CGSize
    @State private var didConfigure = false

    func body(content: Content) -> some View {
        content.background(
            WindowAccessor { window in
                guard let window, !didConfigure else { return }
                didConfigure = true
                window.setContentSize(size)
                window.center()
            }
        )
    }
}

private extension View {
    func initialWindowSizeAndCenter(_ size: CGSize) -> some View {
        modifier(InitialWindowSizeAndCenter(size: size))
    }
}
