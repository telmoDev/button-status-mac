//
//  ContentView.swift
//  baner-demo
//

import SwiftUI

enum MonitorTab: String, CaseIterable, Identifiable {
    case summary = "Resumen"
    case cpu = "CPU"
    case ram = "RAM"
    case network = "Red"
    
    var id: String { rawValue }
    
    var iconName: String {
        switch self {
        case .summary: return "square.grid.2x2.fill"
        case .cpu: return "cpu"
        case .ram: return "memorychip"
        case .network: return "network"
        }
    }
}

struct ContentView: View {
    @ObservedObject var monitor: SystemMonitor
    @State private var selectedTab: MonitorTab = .summary
    
    var body: some View {
        VStack(spacing: 12) {
            // Header with Tab Picker
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: selectedTab.iconName)
                        .font(.title2)
                        .foregroundColor(.blue)
                    Text("Monitor de Sistema")
                        .font(.headline)
                }
                
                Spacer()
                
                Picker("", selection: $selectedTab) {
                    ForEach(MonitorTab.allCases) { tab in
                        Text(tab.rawValue).tag(tab)
                    }
                }
                .pickerStyle(.segmented)
                .frame(width: 220)
            }
            
            Divider()
            
            // Tab Content
            switch selectedTab {
            case .summary:
                SummaryView(monitor: monitor)
            case .cpu:
                CPUDetailView(monitor: monitor)
            case .ram:
                RAMDetailView(monitor: monitor)
            case .network:
                NetworkDetailView(monitor: monitor)
            }
            
            Divider()
            
            // Controls Footer
            HStack {
                Menu {
                    Button("Actualizar cada 1s") { monitor.updateInterval = 1.0 }
                    Button("Actualizar cada 2s") { monitor.updateInterval = 2.0 }
                    Button("Actualizar cada 5s") { monitor.updateInterval = 5.0 }
                } label: {
                    Label(String(format: "%.0fs", monitor.updateInterval), systemImage: "timer")
                        .font(.caption)
                }
                .menuStyle(.borderlessButton)
                .fixedSize()
                
                Spacer()
                
                Button(action: {
                    monitor.updateAllStats()
                }) {
                    Image(systemName: "arrow.clockwise")
                        .font(.caption)
                }
                .buttonStyle(.plain)
                .help("Actualizar ahora")
                
                Spacer()
                
                Button(action: {
                    NSApplication.shared.terminate(nil)
                }) {
                    HStack(spacing: 4) {
                        Image(systemName: "power")
                        Text("Salir")
                    }
                    .font(.caption)
                    .foregroundColor(.red)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(14)
        .frame(width: 370)
    }
}

// MARK: - Summary View (CPU + RAM + Network Mini Cards)
struct SummaryView: View {
    @ObservedObject var monitor: SystemMonitor
    
    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 10) {
                // CPU Mini Card
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Label("Procesador CPU", systemImage: "cpu")
                            .font(.caption)
                            .fontWeight(.semibold)
                        Spacer()
                        StatusBadge(text: monitor.cpuStatusText, color: monitor.cpuStatusColor)
                    }
                    
                    HStack(spacing: 12) {
                        GaugeRing(percentage: monitor.cpuUsagePercentage, color: monitor.cpuStatusColor, formatted: monitor.formattedCpuPercentage, label: "Uso")
                            .frame(width: 55, height: 55)
                        
                        VStack(alignment: .leading, spacing: 2) {
                            MetricRow(label: "Usuario", value: monitor.formattedCpuUser, color: .blue)
                            MetricRow(label: "Sistema", value: monitor.formattedCpuSystem, color: .orange)
                            MetricRow(label: "Inactivo", value: monitor.formattedCpuIdle, color: .secondary)
                        }
                        .font(.caption2)
                    }
                }
                .padding(8)
                .background(Color.primary.opacity(0.04))
                .cornerRadius(8)
                
                // RAM Mini Card
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Label("Memoria RAM", systemImage: "memorychip")
                            .font(.caption)
                            .fontWeight(.semibold)
                        Spacer()
                        StatusBadge(text: monitor.ramStatusText, color: monitor.ramStatusColor)
                    }
                    
                    HStack(spacing: 12) {
                        GaugeRing(percentage: monitor.ramUsagePercentage, color: monitor.ramStatusColor, formatted: monitor.formattedRamPercentage, label: "En Uso")
                            .frame(width: 55, height: 55)
                        
                        VStack(alignment: .leading, spacing: 2) {
                            MetricRow(label: "En Uso", value: monitor.formattedUsedGB, color: monitor.ramStatusColor)
                            MetricRow(label: "Disponible", value: monitor.formattedFreeGB, color: .secondary)
                            MetricRow(label: "Total", value: monitor.formattedTotalGB, color: .primary)
                        }
                        .font(.caption2)
                    }
                }
                .padding(8)
                .background(Color.primary.opacity(0.04))
                .cornerRadius(8)
                
                // Network Mini Card
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Label("Red / Tráfico", systemImage: "network")
                            .font(.caption)
                            .fontWeight(.semibold)
                        Spacer()
                        StatusBadge(text: monitor.networkStatusText, color: monitor.networkStatusColor)
                    }
                    
                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 3) {
                            HStack {
                                Image(systemName: "arrow.down.circle.fill")
                                    .foregroundColor(.green)
                                Text("Descarga:")
                                    .foregroundColor(.secondary)
                                Spacer()
                                Text(monitor.formattedDownloadRate)
                                    .fontWeight(.bold)
                                    .foregroundColor(.green)
                            }
                            
                            HStack {
                                Image(systemName: "arrow.up.circle.fill")
                                    .foregroundColor(.blue)
                                Text("Subida:")
                                    .foregroundColor(.secondary)
                                Spacer()
                                Text(monitor.formattedUploadRate)
                                    .fontWeight(.bold)
                                    .foregroundColor(.blue)
                            }
                        }
                        .font(.caption2)
                    }
                }
                .padding(8)
                .background(Color.primary.opacity(0.04))
                .cornerRadius(8)
            }
        }
        .frame(maxHeight: 330)
    }
}

// MARK: - CPU Detail View
struct CPUDetailView: View {
    @ObservedObject var monitor: SystemMonitor
    
    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Text("Detalle del Procesador")
                    .font(.subheadline)
                    .fontWeight(.medium)
                Spacer()
                StatusBadge(text: monitor.cpuStatusText, color: monitor.cpuStatusColor)
            }
            
            HStack(spacing: 20) {
                GaugeRing(percentage: monitor.cpuUsagePercentage, color: monitor.cpuStatusColor, formatted: monitor.formattedCpuPercentage, label: "Total")
                    .frame(width: 80, height: 80)
                
                VStack(alignment: .leading, spacing: 4) {
                    MetricRow(label: "Usuario", value: monitor.formattedCpuUser, color: .blue)
                    MetricRow(label: "Sistema", value: monitor.formattedCpuSystem, color: .orange)
                    MetricRow(label: "Libre/Inactivo", value: monitor.formattedCpuIdle, color: .secondary)
                    MetricRow(label: "Núcleos Activos", value: "\(monitor.activeProcessorCount)", color: .primary)
                }
                .font(.caption)
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text("Distribución de Carga")
                    .font(.caption2)
                    .foregroundColor(.secondary)
                
                GeometryReader { geo in
                    HStack(spacing: 2) {
                        let userW = geo.size.width * CGFloat(monitor.cpuUserPercentage / 100.0)
                        let sysW = geo.size.width * CGFloat(monitor.cpuSystemPercentage / 100.0)
                        let idleW = max(0, geo.size.width - userW - sysW)
                        
                        RoundedRectangle(cornerRadius: 3).fill(Color.blue).frame(width: userW)
                        RoundedRectangle(cornerRadius: 3).fill(Color.orange).frame(width: sysW)
                        RoundedRectangle(cornerRadius: 3).fill(Color.gray.opacity(0.3)).frame(width: idleW)
                    }
                }
                .frame(height: 8)
                .cornerRadius(4)
                
                HStack(spacing: 12) {
                    LegendItem(color: .blue, title: "Usuario", detail: monitor.formattedCpuUser)
                    LegendItem(color: .orange, title: "Sistema", detail: monitor.formattedCpuSystem)
                    LegendItem(color: .gray.opacity(0.6), title: "Inactivo", detail: monitor.formattedCpuIdle)
                }
                .font(.caption2)
            }
            .padding(8)
            .background(Color.primary.opacity(0.03))
            .cornerRadius(8)
            
            if !monitor.cpuHistory.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Historial CPU")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                    SparklineView(data: monitor.cpuHistory, color: monitor.cpuStatusColor)
                        .frame(height: 35)
                }
            }
        }
    }
}

// MARK: - RAM Detail View
struct RAMDetailView: View {
    @ObservedObject var monitor: SystemMonitor
    
    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Text("Detalle de Memoria RAM")
                    .font(.subheadline)
                    .fontWeight(.medium)
                Spacer()
                StatusBadge(text: monitor.ramStatusText, color: monitor.ramStatusColor)
            }
            
            HStack(spacing: 20) {
                GaugeRing(percentage: monitor.ramUsagePercentage, color: monitor.ramStatusColor, formatted: monitor.formattedRamPercentage, label: "En Uso")
                    .frame(width: 80, height: 80)
                
                VStack(alignment: .leading, spacing: 4) {
                    MetricRow(label: "En Uso", value: monitor.formattedUsedGB, color: monitor.ramStatusColor)
                    MetricRow(label: "Disponible", value: monitor.formattedFreeGB, color: .secondary)
                    MetricRow(label: "Total RAM", value: monitor.formattedTotalGB, color: .primary)
                }
                .font(.caption)
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text("Desglose de Memoria")
                    .font(.caption2)
                    .foregroundColor(.secondary)
                
                GeometryReader { geo in
                    HStack(spacing: 2) {
                        let total = Double(monitor.totalBytes > 0 ? monitor.totalBytes : 1)
                        let appWidth = geo.size.width * CGFloat(Double(monitor.appBytes) / total)
                        let wiredWidth = geo.size.width * CGFloat(Double(monitor.wiredBytes) / total)
                        let compWidth = geo.size.width * CGFloat(Double(monitor.compressedBytes) / total)
                        let freeWidth = max(0, geo.size.width - appWidth - wiredWidth - compWidth)
                        
                        RoundedRectangle(cornerRadius: 3).fill(Color.blue).frame(width: appWidth)
                        RoundedRectangle(cornerRadius: 3).fill(Color.purple).frame(width: wiredWidth)
                        RoundedRectangle(cornerRadius: 3).fill(Color.orange).frame(width: compWidth)
                        RoundedRectangle(cornerRadius: 3).fill(Color.gray.opacity(0.3)).frame(width: freeWidth)
                    }
                }
                .frame(height: 8)
                .cornerRadius(4)
                
                HStack(spacing: 8) {
                    LegendItem(color: .blue, title: "Apps", detail: monitor.formattedAppGB)
                    LegendItem(color: .purple, title: "Wired", detail: monitor.formattedWiredGB)
                    LegendItem(color: .orange, title: "Comp.", detail: monitor.formattedCompressedGB)
                    LegendItem(color: .gray.opacity(0.6), title: "Libre", detail: monitor.formattedFreeGB)
                }
                .font(.caption2)
            }
            .padding(8)
            .background(Color.primary.opacity(0.03))
            .cornerRadius(8)
            
            if !monitor.ramHistory.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Historial RAM")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                    SparklineView(data: monitor.ramHistory, color: monitor.ramStatusColor)
                        .frame(height: 35)
                }
            }
        }
    }
}

// MARK: - Network Detail View
struct NetworkDetailView: View {
    @ObservedObject var monitor: SystemMonitor
    
    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Text("Tráfico de Red")
                    .font(.subheadline)
                    .fontWeight(.medium)
                Spacer()
                StatusBadge(text: monitor.networkStatusText, color: monitor.networkStatusColor)
            }
            
            // Speed Cards
            HStack(spacing: 12) {
                // Download Speed Card
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Image(systemName: "arrow.down.circle.fill")
                            .foregroundColor(.green)
                        Text("Descarga")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    Text(monitor.formattedDownloadRate)
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .foregroundColor(.green)
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.green.opacity(0.08))
                .cornerRadius(8)
                
                // Upload Speed Card
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Image(systemName: "arrow.up.circle.fill")
                            .foregroundColor(.blue)
                        Text("Subida")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    Text(monitor.formattedUploadRate)
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .foregroundColor(.blue)
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.blue.opacity(0.08))
                .cornerRadius(8)
            }
            
            // Totals Row
            VStack(alignment: .leading, spacing: 6) {
                Text("Datos Transferidos (Desde inicio)")
                    .font(.caption2)
                    .foregroundColor(.secondary)
                
                HStack {
                    MetricRow(label: "Recibidos", value: monitor.formattedTotalRx, color: .green)
                    Spacer(minLength: 20)
                    MetricRow(label: "Enviados", value: monitor.formattedTotalTx, color: .blue)
                }
                .font(.caption)
            }
            .padding(8)
            .background(Color.primary.opacity(0.03))
            .cornerRadius(8)
            
            // Download Sparkline
            if !monitor.downloadHistory.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("Historial de Descarga")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                        Spacer()
                    }
                    RateSparklineView(data: monitor.downloadHistory, color: .green)
                        .frame(height: 35)
                }
            }
        }
    }
}

// MARK: - Reusable UI Components
struct GaugeRing: View {
    let percentage: Double
    let color: Color
    let formatted: String
    let label: String
    
    var body: some View {
        ZStack {
            Circle()
                .stroke(Color.primary.opacity(0.1), lineWidth: 7)
            
            Circle()
                .trim(from: 0, to: CGFloat(percentage / 100.0))
                .stroke(
                    AngularGradient(
                        gradient: Gradient(colors: [color.opacity(0.7), color]),
                        center: .center,
                        startAngle: .degrees(0),
                        endAngle: .degrees(360)
                    ),
                    style: StrokeStyle(lineWidth: 7, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .animation(.easeInOut(duration: 0.4), value: percentage)
            
            VStack(spacing: 1) {
                Text(formatted)
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                Text(label)
                    .font(.system(size: 9))
                    .foregroundColor(.secondary)
            }
        }
    }
}

struct StatusBadge: View {
    let text: String
    let color: Color
    
    var body: some View {
        HStack(spacing: 4) {
            Circle()
                .fill(color)
                .frame(width: 6, height: 6)
            Text(text)
                .font(.caption2)
                .fontWeight(.medium)
                .foregroundColor(color)
        }
        .padding(.horizontal, 7)
        .padding(.vertical, 3)
        .background(color.opacity(0.12))
        .cornerRadius(10)
    }
}

struct MetricRow: View {
    let label: String
    let value: String
    let color: Color
    
    var body: some View {
        HStack {
            Text(label)
                .foregroundColor(.secondary)
            Spacer()
            Text(value)
                .fontWeight(.semibold)
                .foregroundColor(color)
        }
    }
}

struct LegendItem: View {
    let color: Color
    let title: String
    let detail: String
    
    var body: some View {
        HStack(spacing: 3) {
            Circle()
                .fill(color)
                .frame(width: 5, height: 5)
            VStack(alignment: .leading, spacing: 0) {
                Text(title)
                    .fontWeight(.medium)
                Text(detail)
                    .foregroundColor(.secondary)
            }
        }
    }
}

struct SparklineView: View {
    let data: [Double]
    let color: Color
    
    var body: some View {
        GeometryReader { geo in
            if data.count > 1 {
                Path { path in
                    let step = geo.size.width / CGFloat(data.count - 1)
                    
                    for (index, val) in data.enumerated() {
                        let x = CGFloat(index) * step
                        let normalizedY = CGFloat(val / 100.0)
                        let y = geo.size.height * (1.0 - normalizedY)
                        
                        if index == 0 {
                            path.move(to: CGPoint(x: x, y: y))
                        } else {
                            path.addLine(to: CGPoint(x: x, y: y))
                        }
                    }
                }
                .stroke(color, style: StrokeStyle(lineWidth: 1.8, lineCap: .round, lineJoin: .round))
                .background(
                    Path { path in
                        let step = geo.size.width / CGFloat(data.count - 1)
                        path.move(to: CGPoint(x: 0, y: geo.size.height))
                        for (index, val) in data.enumerated() {
                            let x = CGFloat(index) * step
                            let normalizedY = CGFloat(val / 100.0)
                            let y = geo.size.height * (1.0 - normalizedY)
                            path.addLine(to: CGPoint(x: x, y: y))
                        }
                        path.addLine(to: CGPoint(x: geo.size.width, y: geo.size.height))
                        path.closeSubpath()
                    }
                    .fill(
                        LinearGradient(
                            gradient: Gradient(colors: [color.opacity(0.2), color.opacity(0.0)]),
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                )
            }
        }
    }
}

struct RateSparklineView: View {
    let data: [Double]
    let color: Color
    
    var body: some View {
        GeometryReader { geo in
            if data.count > 1 {
                let maxVal = max(data.max() ?? 1.0, 1.0)
                
                Path { path in
                    let step = geo.size.width / CGFloat(data.count - 1)
                    
                    for (index, val) in data.enumerated() {
                        let x = CGFloat(index) * step
                        let normalizedY = CGFloat(val / maxVal)
                        let y = geo.size.height * (1.0 - normalizedY)
                        
                        if index == 0 {
                            path.move(to: CGPoint(x: x, y: y))
                        } else {
                            path.addLine(to: CGPoint(x: x, y: y))
                        }
                    }
                }
                .stroke(color, style: StrokeStyle(lineWidth: 1.8, lineCap: .round, lineJoin: .round))
                .background(
                    Path { path in
                        let step = geo.size.width / CGFloat(data.count - 1)
                        path.move(to: CGPoint(x: 0, y: geo.size.height))
                        for (index, val) in data.enumerated() {
                            let x = CGFloat(index) * step
                            let normalizedY = CGFloat(val / maxVal)
                            let y = geo.size.height * (1.0 - normalizedY)
                            path.addLine(to: CGPoint(x: x, y: y))
                        }
                        path.addLine(to: CGPoint(x: geo.size.width, y: geo.size.height))
                        path.closeSubpath()
                    }
                    .fill(
                        LinearGradient(
                            gradient: Gradient(colors: [color.opacity(0.2), color.opacity(0.0)]),
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                )
            }
        }
    }
}

#Preview {
    ContentView(monitor: SystemMonitor())
}
