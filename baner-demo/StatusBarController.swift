//
//  StatusBarController.swift
//  baner-demo
//

import SwiftUI
import AppKit
import Combine

class StatusBarController: NSObject, ObservableObject {
    private var statusItem: NSStatusItem!
    private var popover: NSPopover!
    var monitor: SystemMonitor
    private var cancellables = Set<AnyCancellable>()
    private var hostingView: NSHostingView<MenuBarStatusView>?
    
    init(monitor: SystemMonitor) {
        self.monitor = monitor
        super.init()
        setupStatusBar()
    }
    
    private func setupStatusBar() {
        // Run purely as an accessory app (menu bar only, no dock icon)
        NSApp.setActivationPolicy(.accessory)
        
        // Setup Popover
        let popover = NSPopover()
        popover.contentSize = NSSize(width: 370, height: 400)
        popover.behavior = .transient
        popover.animates = true
        popover.contentViewController = NSHostingController(rootView: ContentView(monitor: monitor))
        self.popover = popover
        
        // Setup Status Item
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        
        if let button = statusItem.button {
            let menuBarView = MenuBarStatusView(monitor: monitor) { [weak self] in
                self?.togglePopover()
            }
            
            let hosting = NSHostingView(rootView: menuBarView)
            self.hostingView = hosting
            
            let initialSize = hosting.fittingSize
            let height = button.bounds.height > 0 ? button.bounds.height : 22
            hosting.frame = NSRect(x: 0, y: 0, width: initialSize.width > 0 ? initialSize.width : 180, height: height)
            
            button.addSubview(hosting)
            statusItem.length = initialSize.width > 0 ? initialSize.width : 180
            
            // Listen to monitor updates to adjust status bar item length
            monitor.objectWillChange
                .receive(on: DispatchQueue.main)
                .sink { [weak self] _ in
                    DispatchQueue.main.async {
                        self?.updateWidth()
                    }
                }
                .store(in: &cancellables)
        }
    }
    
    private func updateWidth() {
        guard let hosting = hostingView, let button = statusItem.button else { return }
        hosting.layoutSubtreeIfNeeded()
        let fittingSize = hosting.fittingSize
        if fittingSize.width > 0 {
            let height = button.bounds.height > 0 ? button.bounds.height : 22
            hosting.frame = NSRect(x: 0, y: 0, width: fittingSize.width, height: height)
            statusItem.length = fittingSize.width
        }
    }
    
    func togglePopover() {
        if let button = statusItem.button {
            if popover.isShown {
                popover.performClose(nil)
            } else {
                popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
                NSApp.activate(ignoringOtherApps: true)
            }
        }
    }
}

// Custom SwiftUI Menu Bar Item View
struct MenuBarStatusView: View {
    @ObservedObject var monitor: SystemMonitor
    var onClick: () -> Void
    
    var body: some View {
        HStack(spacing: 6) {
            // Network
            HStack(spacing: 2) {
                Image(systemName: "arrow.down.circle.fill")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(.green)
                Text(monitor.formattedShortDownloadRate)
            }
            
            Text("•")
                .foregroundColor(.secondary.opacity(0.4))
            
            // CPU
            HStack(spacing: 2) {
                Image(systemName: "cpu.fill")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(monitor.cpuStatusColor)
                Text(monitor.formattedCpuPercentage)
            }
            
            Text("•")
                .foregroundColor(.secondary.opacity(0.4))
            
            // RAM
            HStack(spacing: 2) {
                Image(systemName: "memorychip.fill")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(monitor.ramStatusColor)
                Text(monitor.formattedRamPercentage)
            }
        }
        .font(.system(size: 11, weight: .semibold, design: .monospaced))
        .padding(.horizontal, 4)
        .contentShape(Rectangle())
        .onTapGesture {
            onClick()
        }
    }
}
