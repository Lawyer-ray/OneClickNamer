import SwiftUI

/// 调试窗口视图
struct DebugWindowView: View {
    @ObservedObject var debugManager = DebugManager.shared
    @State private var selectedLog: DebugLog?
    @State private var isAutoScroll = true
    @State private var filterText = ""
    
    var filteredLogs: [DebugLog] {
        if filterText.isEmpty {
            return debugManager.logs
        } else {
            return debugManager.logs.filter { log in
                log.title.localizedCaseInsensitiveContains(filterText) ||
                log.content.localizedCaseInsensitiveContains(filterText)
            }
        }
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            DebugHeaderView(
                onClose: { 
                    debugManager.isDebugWindowVisible = false 
                },
                onClear: { debugManager.clearLogs() },
                isAutoScroll: $isAutoScroll,
                filterText: $filterText
            )
            
            Divider()
            
            // Content
            HStack(spacing: 0) {
                // Log list
                DebugLogListView(
                    logs: filteredLogs,
                    selectedLog: $selectedLog,
                    isAutoScroll: isAutoScroll
                )
                
                Divider()
                
                // Detail view
                if let selectedLog = selectedLog {
                    DebugLogDetailView(log: selectedLog)
                        .frame(minWidth: 300)
                } else {
                    VStack {
                        Text("选择一个日志查看详情")
                            .foregroundColor(.secondary)
                    }
                    .frame(minWidth: 300)
                    .background(Color(NSColor.controlBackgroundColor))
                }
            }
        }
        .frame(width: 800, height: 500)
        .background(MacOSDesignSystem.Colors.backgroundElevated)
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color(NSColor.separatorColor).opacity(0.1), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.1), radius: 8, x: 0, y: 4)
        .padding()
    }
}

/// 调试窗口头部视图
struct DebugHeaderView: View {
    let onClose: () -> Void
    let onClear: () -> Void
    @Binding var isAutoScroll: Bool
    @Binding var filterText: String
    
    var body: some View {
        HStack {
            // Title
            HStack(spacing: MacOSDesignSystem.Spacing.small) {
                Image(systemName: "ladybug")
                    .foregroundColor(.orange)
                
                Text("调试窗口")
                    .font(MacOSDesignSystem.Typography.title3)
                    .foregroundColor(MacOSDesignSystem.Colors.textPrimary)
            }
            
            Spacer()
            
            // Search field
            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(.secondary)
                
                TextField("搜索日志...", text: $filterText)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .frame(width: 200)
            }
            
            // Auto scroll toggle
            Toggle("自动滚动", isOn: $isAutoScroll)
                .toggleStyle(CheckboxToggleStyle())
            
            // Clear button
            Button(action: onClear) {
                Image(systemName: "trash")
                    .font(.system(size: 14))
            }
            .buttonStyle(PlainButtonStyle())
            .help("清空日志")
            .padding(6)
            .background(Color(NSColor.controlColor))
            .cornerRadius(6)
            
            // Close button
            Button(action: onClose) {
                Image(systemName: "xmark")
                    .font(.system(size: 12))
            }
            .buttonStyle(PlainButtonStyle())
            .help("关闭调试窗口")
            .padding(6)
            .background(Color(NSColor.controlColor))
            .cornerRadius(6)
        }
        .padding(MacOSDesignSystem.Spacing.medium)
        .background(MacOSDesignSystem.Colors.backgroundSecondary)
    }
}

/// 调试日志列表视图
struct DebugLogListView: View {
    let logs: [DebugLog]
    @Binding var selectedLog: DebugLog?
    let isAutoScroll: Bool
    
    var body: some View {
        ScrollViewReader { proxy in
            List(logs, id: \.id, selection: $selectedLog) { log in
                DebugLogRowView(log: log)
                    .tag(log)
                    .listRowBackground(
                        selectedLog?.id == log.id ?
                        MacOSDesignSystem.Colors.selectionBackground :
                        Color.clear
                    )
            }
            .listStyle(PlainListStyle())
            .frame(minWidth: 300)
            .onChange(of: logs.count) { _, _ in
                if isAutoScroll && !logs.isEmpty {
                    withAnimation {
                        proxy.scrollTo(logs.last?.id)
                    }
                }
            }
        }
    }
}

/// 调试日志行视图
struct DebugLogRowView: View {
    let log: DebugLog
    
    var body: some View {
        HStack(spacing: MacOSDesignSystem.Spacing.small) {
            // Icon
            Image(systemName: log.type.icon)
                .font(.system(size: 12))
                .foregroundColor(log.type.color)
                .frame(width: 16)
            
            // Content
            VStack(alignment: .leading, spacing: MacOSDesignSystem.Spacing.xxsmall) {
                HStack {
                    Text(log.title)
                        .font(MacOSDesignSystem.Typography.bodySmall)
                        .foregroundColor(MacOSDesignSystem.Colors.textPrimary)
                        .lineLimit(1)
                    
                    Spacer()
                    
                    Text(log.formattedTime)
                        .font(MacOSDesignSystem.Typography.caption)
                        .foregroundColor(MacOSDesignSystem.Colors.textTertiary)
                }
                
                Text(log.content.prefix(50) + (log.content.count > 50 ? "..." : ""))
                    .font(MacOSDesignSystem.Typography.caption)
                    .foregroundColor(MacOSDesignSystem.Colors.textSecondary)
                    .lineLimit(1)
            }
        }
        .padding(MacOSDesignSystem.Spacing.small)
        .background(Color.clear)
    }
}

/// 调试日志详情视图
struct DebugLogDetailView: View {
    let log: DebugLog
    @State private var isWrapped = false
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Image(systemName: log.type.icon)
                    .foregroundColor(log.type.color)
                
                Text(log.title)
                    .font(MacOSDesignSystem.Typography.body)
                    .foregroundColor(MacOSDesignSystem.Colors.textPrimary)
                
                Spacer()
                
                Text(log.formattedTime)
                    .font(MacOSDesignSystem.Typography.caption)
                    .foregroundColor(MacOSDesignSystem.Colors.textTertiary)
            }
            .padding(MacOSDesignSystem.Spacing.medium)
            .background(MacOSDesignSystem.Colors.backgroundSecondary)
            
            Divider()
            
            // Content
            ScrollView {
                Text(log.content)
                    .font(MacOSDesignSystem.Typography.mono)
                    .foregroundColor(MacOSDesignSystem.Colors.textPrimary)
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(MacOSDesignSystem.Spacing.medium)
            }
            .background(MacOSDesignSystem.Colors.background)
            
            // Footer
            HStack {
                Spacer()
                
                Button("复制") {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(log.content, forType: .string)
                }
                .buttonStyle(PlainButtonStyle())
            }
            .padding(MacOSDesignSystem.Spacing.medium)
            .background(MacOSDesignSystem.Colors.backgroundSecondary)
        }
    }
}