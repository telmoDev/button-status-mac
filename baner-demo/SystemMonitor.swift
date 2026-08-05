//
//  SystemMonitor.swift
//  baner-demo
//

import Foundation
import MachO
import SwiftUI
import Combine

class SystemMonitor: ObservableObject {
    // MARK: - RAM Properties
    @Published var ramUsagePercentage: Double = 0.0
    @Published var usedBytes: UInt64 = 0
    @Published var totalBytes: UInt64 = 0
    @Published var freeBytes: UInt64 = 0
    @Published var appBytes: UInt64 = 0
    @Published var wiredBytes: UInt64 = 0
    @Published var compressedBytes: UInt64 = 0
    @Published var ramHistory: [Double] = []
    
    // MARK: - CPU Properties
    @Published var cpuUsagePercentage: Double = 0.0
    @Published var cpuUserPercentage: Double = 0.0
    @Published var cpuSystemPercentage: Double = 0.0
    @Published var cpuIdlePercentage: Double = 0.0
    @Published var cpuHistory: [Double] = []
    @Published var processorCount: Int = ProcessInfo.processInfo.processorCount
    @Published var activeProcessorCount: Int = ProcessInfo.processInfo.activeProcessorCount
    
    // MARK: - Network Properties
    @Published var downloadRate: Double = 0.0 // Bytes per sec
    @Published var uploadRate: Double = 0.0   // Bytes per sec
    @Published var totalRxBytes: UInt64 = 0
    @Published var totalTxBytes: UInt64 = 0
    @Published var downloadHistory: [Double] = []
    @Published var uploadHistory: [Double] = []
    
    // MARK: - Settings
    @Published var updateInterval: Double = 2.0 {
        didSet {
            startTimer()
        }
    }
    
    private var timer: Timer?
    private var prevCpuLoad: host_cpu_load_info?
    
    private var prevRxBytes: UInt64 = 0
    private var prevTxBytes: UInt64 = 0
    private var lastNetworkCheckTime: Date?
    
    init() {
        updateAllStats()
        startTimer()
        
        // Immediate second reading so initial CPU and Network deltas compute right away
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in
            self?.updateAllStats()
        }
    }
    
    deinit {
        stopTimer()
    }
    
    func startTimer() {
        stopTimer()
        timer = Timer.scheduledTimer(withTimeInterval: updateInterval, repeats: true) { [weak self] _ in
            self?.updateAllStats()
        }
    }
    
    func stopTimer() {
        timer?.invalidate()
        timer = nil
    }
    
    func updateAllStats() {
        updateRAMStats()
        updateCPUStats()
        updateNetworkStats()
    }
    
    // MARK: - RAM Stats Calculation
    private func updateRAMStats() {
        let total = ProcessInfo.processInfo.physicalMemory
        
        var size = mach_msg_type_number_t(MemoryLayout<vm_statistics64_data_t>.size / MemoryLayout<integer_t>.size)
        var vmStats = vm_statistics64_data_t()
        
        let hostPort = mach_host_self()
        let result = withUnsafeMutablePointer(to: &vmStats) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(size)) {
                host_statistics64(hostPort, HOST_VM_INFO64, $0, &size)
            }
        }
        
        if result == KERN_SUCCESS {
            var pageSize: vm_size_t = 0
            host_page_size(hostPort, &pageSize)
            let pageBytes = UInt64(pageSize)
            
            let active = UInt64(vmStats.active_count) * pageBytes
            let inactive = UInt64(vmStats.inactive_count) * pageBytes
            let wire = UInt64(vmStats.wire_count) * pageBytes
            let compressed = UInt64(vmStats.compressor_page_count) * pageBytes
            let free = UInt64(vmStats.free_count) * pageBytes
            let purgeable = UInt64(vmStats.purgeable_count) * pageBytes
            
            let app = active > purgeable ? (active - purgeable) : active
            let wired = wire
            let comp = compressed
            
            let totalUsed = app + wired + comp
            let calculatedFree = total > totalUsed ? (total - totalUsed) : (free + inactive)
            let pct = min(100.0, max(0.0, (Double(totalUsed) / Double(total)) * 100.0))
            
            DispatchQueue.main.async {
                self.totalBytes = total
                self.appBytes = app
                self.wiredBytes = wired
                self.compressedBytes = comp
                self.usedBytes = totalUsed
                self.freeBytes = calculatedFree
                self.ramUsagePercentage = pct
                
                self.ramHistory.append(pct)
                if self.ramHistory.count > 25 {
                    self.ramHistory.removeFirst()
                }
            }
        }
    }
    
    // MARK: - CPU Stats Calculation
    private func updateCPUStats() {
        var size = mach_msg_type_number_t(MemoryLayout<host_cpu_load_info_data_t>.size / MemoryLayout<integer_t>.size)
        var cpuLoad = host_cpu_load_info_data_t()
        
        let hostPort = mach_host_self()
        let result = withUnsafeMutablePointer(to: &cpuLoad) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(size)) {
                host_statistics(hostPort, HOST_CPU_LOAD_INFO, $0, &size)
            }
        }
        
        if result == KERN_SUCCESS {
            if let prev = prevCpuLoad {
                let userTicks = Double(cpuLoad.cpu_ticks.0 > prev.cpu_ticks.0 ? cpuLoad.cpu_ticks.0 - prev.cpu_ticks.0 : 0)
                let systemTicks = Double(cpuLoad.cpu_ticks.1 > prev.cpu_ticks.1 ? cpuLoad.cpu_ticks.1 - prev.cpu_ticks.1 : 0)
                let idleTicks = Double(cpuLoad.cpu_ticks.2 > prev.cpu_ticks.2 ? cpuLoad.cpu_ticks.2 - prev.cpu_ticks.2 : 0)
                let niceTicks = Double(cpuLoad.cpu_ticks.3 > prev.cpu_ticks.3 ? cpuLoad.cpu_ticks.3 - prev.cpu_ticks.3 : 0)
                
                let totalTicks = userTicks + systemTicks + idleTicks + niceTicks
                
                if totalTicks > 0 {
                    let userPct = ((userTicks + niceTicks) / totalTicks) * 100.0
                    let sysPct = (systemTicks / totalTicks) * 100.0
                    let idlePct = (idleTicks / totalTicks) * 100.0
                    let totalUsage = userPct + sysPct
                    
                    DispatchQueue.main.async {
                        self.cpuUserPercentage = userPct
                        self.cpuSystemPercentage = sysPct
                        self.cpuIdlePercentage = idlePct
                        self.cpuUsagePercentage = min(100.0, max(0.0, totalUsage))
                        
                        self.cpuHistory.append(self.cpuUsagePercentage)
                        if self.cpuHistory.count > 25 {
                            self.cpuHistory.removeFirst()
                        }
                    }
                }
            }
            self.prevCpuLoad = cpuLoad
        }
    }
    
    // MARK: - Network Stats Calculation
    private func updateNetworkStats() {
        var ifaddr: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&ifaddr) == 0, let firstAddr = ifaddr else { return }
        defer { freeifaddrs(ifaddr) }
        
        var currentRx: UInt64 = 0
        var currentTx: UInt64 = 0
        
        var ptr: UnsafeMutablePointer<ifaddrs>? = firstAddr
        while ptr != nil {
            guard let p = ptr else { break }
            let flags = Int32(p.pointee.ifa_flags)
            let addr = p.pointee.ifa_addr.pointee
            
            if (flags & IFF_LOOPBACK) == 0 && (flags & IFF_UP) != 0 && addr.sa_family == UInt8(AF_LINK) {
                if let data = p.pointee.ifa_data {
                    let networkData = data.assumingMemoryBound(to: if_data.self)
                    currentRx += UInt64(networkData.pointee.ifi_ibytes)
                    currentTx += UInt64(networkData.pointee.ifi_obytes)
                }
            }
            ptr = p.pointee.ifa_next
        }
        
        let now = Date()
        if let lastTime = lastNetworkCheckTime, prevRxBytes > 0 {
            let timeInterval = now.timeIntervalSince(lastTime)
            if timeInterval > 0 {
                let rxDelta = currentRx >= prevRxBytes ? (currentRx - prevRxBytes) : (UInt64(UInt32.max) - prevRxBytes + currentRx)
                let txDelta = currentTx >= prevTxBytes ? (currentTx - prevTxBytes) : (UInt64(UInt32.max) - prevTxBytes + currentTx)
                
                let rxRate = Double(rxDelta) / timeInterval
                let txRate = Double(txDelta) / timeInterval
                
                DispatchQueue.main.async {
                    self.downloadRate = rxRate
                    self.uploadRate = txRate
                    self.totalRxBytes = currentRx
                    self.totalTxBytes = currentTx
                    
                    self.downloadHistory.append(rxRate)
                    if self.downloadHistory.count > 25 {
                        self.downloadHistory.removeFirst()
                    }
                    
                    self.uploadHistory.append(txRate)
                    if self.uploadHistory.count > 25 {
                        self.uploadHistory.removeFirst()
                    }
                }
            }
        } else {
            DispatchQueue.main.async {
                self.totalRxBytes = currentRx
                self.totalTxBytes = currentTx
            }
        }
        
        self.prevRxBytes = currentRx
        self.prevTxBytes = currentTx
        self.lastNetworkCheckTime = now
    }
    
    // MARK: - Formatters & Status
    var formattedRamPercentage: String {
        return String(format: "%.0f%%", ramUsagePercentage)
    }
    
    var formattedCpuPercentage: String {
        return String(format: "%.0f%%", cpuUsagePercentage)
    }
    
    var formattedDownloadRate: String {
        return formatRate(downloadRate)
    }
    
    var formattedUploadRate: String {
        return formatRate(uploadRate)
    }
    
    var formattedShortDownloadRate: String {
        return formatShortRate(downloadRate)
    }
    
    var formattedShortUploadRate: String {
        return formatShortRate(uploadRate)
    }
    
    var formattedTotalRx: String { formatDataSize(totalRxBytes) }
    var formattedTotalTx: String { formatDataSize(totalTxBytes) }
    
    var formattedUsedGB: String { formatBytes(usedBytes) }
    var formattedTotalGB: String { formatBytes(totalBytes) }
    var formattedFreeGB: String { formatBytes(freeBytes) }
    var formattedAppGB: String { formatBytes(appBytes) }
    var formattedWiredGB: String { formatBytes(wiredBytes) }
    var formattedCompressedGB: String { formatBytes(compressedBytes) }
    
    var formattedCpuUser: String { String(format: "%.1f%%", cpuUserPercentage) }
    var formattedCpuSystem: String { String(format: "%.1f%%", cpuSystemPercentage) }
    var formattedCpuIdle: String { String(format: "%.1f%%", cpuIdlePercentage) }
    
    private func formatBytes(_ bytes: UInt64) -> String {
        let gigabytes = Double(bytes) / (1024.0 * 1024.0 * 1024.0)
        return String(format: "%.2f GB", gigabytes)
    }
    
    private func formatDataSize(_ bytes: UInt64) -> String {
        let gb = Double(bytes) / (1024.0 * 1024.0 * 1024.0)
        if gb >= 1.0 {
            return String(format: "%.2f GB", gb)
        }
        let mb = Double(bytes) / (1024.0 * 1024.0)
        return String(format: "%.1f MB", mb)
    }
    
    func formatRate(_ bytesPerSec: Double) -> String {
        if bytesPerSec >= 1_073_741_824.0 {
            return String(format: "%.2f GB/s", bytesPerSec / 1_073_741_824.0)
        } else if bytesPerSec >= 1_048_576.0 {
            return String(format: "%.1f MB/s", bytesPerSec / 1_048_576.0)
        } else if bytesPerSec >= 1024.0 {
            return String(format: "%.1f KB/s", bytesPerSec / 1024.0)
        } else {
            return String(format: "%.0f B/s", bytesPerSec)
        }
    }
    
    func formatShortRate(_ bytesPerSec: Double) -> String {
        if bytesPerSec >= 1_048_576.0 {
            return String(format: "%.1fM", bytesPerSec / 1_048_576.0)
        } else if bytesPerSec >= 1024.0 {
            return String(format: "%.0fK", bytesPerSec / 1024.0)
        } else {
            return String(format: "%.0fB", bytesPerSec)
        }
    }
    
    var ramStatusColor: Color {
        if ramUsagePercentage >= 85 { return .red }
        if ramUsagePercentage >= 70 { return .orange }
        return .green
    }
    
    var ramStatusText: String {
        if ramUsagePercentage >= 85 { return "Crítico" }
        if ramUsagePercentage >= 70 { return "Alto" }
        return "Normal"
    }
    
    var cpuStatusColor: Color {
        if cpuUsagePercentage >= 85 { return .red }
        if cpuUsagePercentage >= 60 { return .orange }
        return .blue
    }
    
    var cpuStatusText: String {
        if cpuUsagePercentage >= 85 { return "Carga Alta" }
        if cpuUsagePercentage >= 60 { return "Moderado" }
        return "Normal"
    }
    
    var networkStatusColor: Color {
        if downloadRate > 5_000_000 || uploadRate > 2_000_000 {
            return .purple
        } else if downloadRate > 500_000 || uploadRate > 200_000 {
            return .blue
        } else {
            return .green
        }
    }
    
    var networkStatusText: String {
        if downloadRate > 5_000_000 || uploadRate > 2_000_000 { return "Alto Tráfico" }
        if downloadRate > 500_000 || uploadRate > 200_000 { return "Activo" }
        return "Reposo"
    }
}
