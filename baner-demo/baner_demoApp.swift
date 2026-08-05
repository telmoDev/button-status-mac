//
//  baner_demoApp.swift
//  baner-demo
//

import SwiftUI
import AppKit

class AppDelegate: NSObject, NSApplicationDelegate {
    var statusBarController: StatusBarController?
    
    func applicationDidFinishLaunching(_ notification: Notification) {
        let monitor = SystemMonitor()
        statusBarController = StatusBarController(monitor: monitor)
    }
}

@main
struct baner_demoApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    
    var body: some Scene {
        Settings {
            EmptyView()
        }
    }
}
