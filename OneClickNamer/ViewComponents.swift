import SwiftUI
import Foundation
import AppKit
import UniformTypeIdentifiers

// 错误横幅组件 - macOS风格
struct ErrorBanner: View {
    var message: String
    let onDismiss: () -> Void
    
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundColor(ThemeColors.error)
                .font(.system(size: 16))
            
            Text(message)
                .foregroundColor(ThemeColors.textPrimary)
                .font(.body)
                .lineLimit(2)
                .truncationMode(.tail)
            
            Spacer()
            
            Button(action: onDismiss) {
                Image(systemName: "xmark")
                    .foregroundColor(.secondary)
                    .font(.caption)
                    .padding(4)
            }
            .buttonStyle(.plain)
        }
        .padding(10)
        .background(ThemeColors.error.opacity(0.1))
        .cornerRadius(6)
        .border(ThemeColors.error, width: 1)
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
    }
}

// 加载覆盖层组件
struct LoadingOverlay: View {
    var body: some View {
        ZStack {
            Color.black.opacity(0.5)
                .edgesIgnoringSafeArea(.all)
            
            VStack(spacing: 20) {
                ProgressView()
                    .progressViewStyle(CircularProgressViewStyle(tint: .white))
                    .scaleEffect(2.0)
                
                Text("处理中...")
                    .font(.headline)
                    .foregroundColor(.white)
            }
            .padding(40)
            .background(Color.secondary.opacity(0.9))
            .cornerRadius(16)
        }
        .transition(.opacity)
        .animation(.easeInOut, value: UUID())
    }
}

// 空状态布局
struct EmptyStateLayout: View {
    var onTapAction: (() -> Void)?
    
    var body: some View {
        VStack(spacing: 20) {
            // 中心图标 - 简化设计
            Image(systemName: "folder.fill.badge.plus")
                .font(.system(size: 60))
                .foregroundColor(ThemeColors.primary)
                .onTapGesture {
                    onTapAction?()
                }
                .contentShape(Rectangle())
            
            // 主要提示文字
            Text("拖放文件到此处")
                .font(.title3.weight(.medium))
                .foregroundColor(ThemeColors.textPrimary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
        .onTapGesture {
            onTapAction?()
        }
    }
}

// 文件状态布局
struct FileStateLayout: View {
    var fileOperationManager: FileOperationManager
    var onEmptyStateTap: (() -> Void)?
    
    var body: some View {
        VStack(spacing: 20) {
            if fileOperationManager.isProcessingFiles {
                VStack(spacing: 10) {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle())
                        .scaleEffect(1.5)
                        .tint(ThemeColors.primary)
                    
                    Text(fileOperationManager.processingMessage)
                        .font(.headline)
                        .foregroundColor(ThemeColors.textPrimary)
                }
            } else if fileOperationManager.droppedFileItems.isEmpty {
                EmptyStateLayout(onTapAction: onEmptyStateTap)
            } else {
                FileNameList(fileOperationManager: fileOperationManager)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
    }
}

// 文件名列表面板
struct FileNameList: View {
    var fileOperationManager: FileOperationManager
    
    // 计算文件列表高度
    private var fileListHeight: CGFloat {        
        let maxHeight: CGFloat = 350
        let itemHeight: CGFloat = 80
        let calculatedHeight = CGFloat(fileOperationManager.droppedFileItems.count) * itemHeight
        return min(calculatedHeight, maxHeight)
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // 列表标题 - macOS风格的简洁标题栏
            HStack {
                Text("文件列表 (\(fileOperationManager.droppedFileItems.count))")
                    .font(.headline)
                    .fontWeight(.medium)
                    .foregroundColor(ThemeColors.textPrimary)
                
                Spacer()
                
                // 清空按钮 - macOS工具栏按钮样式
                Button(action: {                    
                    fileOperationManager.clearAllFiles()
                }) {                    
                    Text("清空")
                        .font(.caption)
                        .foregroundColor(ThemeColors.error)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                }
                .buttonStyle(.plain)
                .help("移除所有文件 (⌘⌫)")
            }
            
            // 文件列表 - macOS风格的列表布局
            ScrollView {
                VStack(spacing: 0) {  // 无边距布局
                    ForEach(fileOperationManager.droppedFileItems) { item in
                        FileNameListItem(
                            item: item,
                            fileOperationManager: fileOperationManager
                        )
                    }
                }
            }
            .frame(minHeight: 200, maxHeight: fileListHeight)
            .background(Color.clear)
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(Color.secondary.opacity(0.2), lineWidth: 1)
            )
            .background(ThemeColors.backgroundSecondary.opacity(0.5))
            .cornerRadius(8)
            
            // 移除文件列表下方的按钮区域，只保留底部的运行按钮
            Spacer()
        }
        .padding(16)  // 减小整体内边距，更符合macOS紧凑布局
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// 文件名列表项
struct FileNameListItem: View {
    var item: FileItem
    var fileOperationManager: FileOperationManager
    
    @State private var backgroundColor: Color = .clear
    
    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(alignment: .center, spacing: 8) {
                HStack(spacing: 5) {
                    Image(systemName: "doc")
                        .font(.system(size: 13))
                        .foregroundColor(ThemeColors.textSecondary)
                    Text(item.url.lastPathComponent)
                        .font(.system(size: 13.5))
                        .foregroundColor(ThemeColors.textPrimary)
                        .lineLimit(1)
                }
                
                Spacer()
                
                // 状态指示器
                if item.isProcessing {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: ThemeColors.primary))
                        .scaleEffect(0.7)
                } else if item.isValid {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.caption)
                        .foregroundColor(ThemeColors.success)
                }
                
                // 复制按钮 - 简约设计
                Button(action: {
                    let pasteboard = NSPasteboard.general
                    pasteboard.clearContents()
                    pasteboard.setString(item.newFileName, forType: .string)
                }) {
                    Image(systemName: "doc.on.doc")
                        .font(.caption)
                        .foregroundColor(ThemeColors.textSecondary)
                }
                .buttonStyle(.plain)
                .disabled(item.newFileName.isEmpty || item.isProcessing)
                .help("复制新文件名 (⌘C)")
                
                // 删除按钮 - 简约设计
                Button(action: {
                    fileOperationManager.removeFileItem(id: item.id)
                }) {
                    Image(systemName: "trash")
                        .font(.caption)
                        .foregroundColor(ThemeColors.textSecondary)
                }
                .buttonStyle(.plain)
                .disabled(item.isProcessing)
                .help("移除此文件 (⌫)")
            }
            
            // 新文件名输入框 - macOS原生风格
            TextField("输入新文件名", text: Binding(
                get: { item.newFileName },
                set: { _ = fileOperationManager.updateFileName(fileItem: item, newName: $0) }
            ))
                .textFieldStyle(.plain)
                .font(.system(size: 13.5))
                .padding(.horizontal, 9)
                .padding(.vertical, 6)
                .background(
                    RoundedRectangle(cornerRadius: 5)
                        .fill(ThemeColors.backgroundSecondary)
                        .overlay(
                            RoundedRectangle(cornerRadius: 5)
                                .stroke(Color.secondary.opacity(0.2), lineWidth: 0.8)
                        )
                )
            
            // 错误信息 - 简约风格错误提示
            if let errorMessage = item.errorMessage {
                HStack(spacing: 4) {
                    Image(systemName: "exclamationmark.triangle")
                        .font(.caption)
                        .foregroundColor(ThemeColors.error)
                    Text(errorMessage)
                        .font(.caption)
                        .foregroundColor(ThemeColors.error)
                        .lineLimit(1)
                    Spacer()
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(backgroundColor)
        .contentShape(Rectangle())
        .onHover { inside in
            backgroundColor = inside ? ThemeColors.backgroundSecondary.opacity(0.4) : .clear
        }
    }
}

// 状态指示器
struct StatusIndicator: View {
    // 定义状态枚举
    enum Status {
        case idle
        case processing
        case success
        case error(message: String)
    }
    
    var status: Status
    
    var body: some View {
        switch status {
        case .idle:
            EmptyView()
        case .processing:
            ProgressView()
                .progressViewStyle(CircularProgressViewStyle(tint: ThemeColors.primary))
                .scaleEffect(0.7)
        case .success:
            Image(systemName: "checkmark.circle.fill")
                .foregroundColor(ThemeColors.success)
        case .error:
            Image(systemName: "xmark.circle.fill")
                .foregroundColor(ThemeColors.error)
        }
    }
}

// 按钮部分
struct ButtonSection: View {
    var fileOperationManager: FileOperationManager
    let apiService: MoonshotService?
    let logger: LogStore
    let onRunButtonAction: () -> Void
    
    var body: some View {
        HStack(spacing: 12) {
            Spacer()
            
            // 添加文件按钮 - macOS风格
            Button(action: { openFileDialog() }) {                
                HStack(spacing: 5) {
                    Image(systemName: "plus")
                        .font(.caption)
                    Text("添加文件")
                        .font(.body)
                }
                .foregroundColor(ThemeColors.textPrimary)
                .padding(.horizontal, 16)
                .padding(.vertical, 6)
                .background(ThemeColors.backgroundSecondary)
                .cornerRadius(6)
                .overlay(
                    RoundedRectangle(cornerRadius: 6)
                        .stroke(Color.secondary.opacity(0.3), lineWidth: 1)
                )
            }
            .buttonStyle(.plain)
            .disabled(fileOperationManager.isProcessingFiles)
            .help("添加文件 (⌘O)")
            
            Spacer()
        }
    }
    
    // 打开文件对话框
    private func openFileDialog() {
        let openPanel = NSOpenPanel()
        openPanel.allowsMultipleSelection = true
        openPanel.canChooseDirectories = false
        openPanel.allowedContentTypes = [] // 允许所有类型的文件
        
        openPanel.begin { result in
            guard result == .OK else { return }
            
            for url in openPanel.urls {
                // 检查是否已经添加了相同的文件
                if !fileOperationManager.droppedFileItems.contains(where: { $0.url == url }) {
                    // 使用正确的处理方法，与拖放区域保持一致
                    Task {
                        await fileOperationManager.addAndProcessFile(url: url, apiService: apiService, logger: logger)
                    }
                }
            }
        }
    }
}

// 标题部分
struct TitleSection: View {
    var body: some View {
        VStack(spacing: 6) {
            // 主标题文本 - macOS风格设计
            Text("一键正名")
                .font(.system(size: 22, weight: .semibold))
                .foregroundColor(ThemeColors.textPrimary)
            
            // 副标题
            Text("识内容，正其名")
                .font(.system(size: 13, weight: .regular))
                .foregroundColor(ThemeColors.textSecondary)
        }
        .padding(.top, 20)
        .padding(.bottom, 10)
    }
}

// 拖放区域视图
struct DropZoneView: View {
    @ObservedObject var fileOperationManager: FileOperationManager
    let apiService: MoonshotService?
    let logger: LogStore
    let onError: (String) -> Void
    
    @State private var isDragOver: Bool = false
    
    var body: some View {
        ZStack {
            // 纯色背景
            ThemeColors.backgroundSecondary
            
            // 文件状态布局
            FileStateLayout(fileOperationManager: fileOperationManager, onEmptyStateTap: openFileDialog)
        }
        .cornerRadius(12)
        .padding()
        .frame(minWidth: 400, minHeight: 350)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(isDragOver ? ThemeColors.primary : ThemeColors.border, lineWidth: isDragOver ? 2 : 1)
        )
        .onDrop(of: [UTType.fileURL], isTargeted: $isDragOver) { providers in
            // 不再强制要求API服务初始化，因为我们已经在FileOperationManager中添加了本地文件名生成作为备选方案
            
            // 处理拖放的文件
            for provider in providers {
                provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: [:]) { (urlData, error) in
                    DispatchQueue.main.async {
                        if let urlData = urlData as? Data, let url = URL(dataRepresentation: urlData, relativeTo: nil) {
                            // 处理文件
                            Task {
                                await fileOperationManager.addAndProcessFile(url: url, apiService: apiService, logger: logger)
                            }
                        }
                    }
                }
            }
            return true
        }
        .animation(.easeInOut, value: isDragOver)
    }
    
    // 打开文件选择对话框
    private func openFileDialog() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [] // 允许所有文件类型
        panel.allowsMultipleSelection = true
        panel.canChooseDirectories = false
        panel.canCreateDirectories = false
        
        if panel.runModal() == .OK {
            for url in panel.urls {
                Task {
                    await fileOperationManager.addAndProcessFile(url: url, apiService: apiService, logger: logger)
                }
            }
        }
    }
}

// 设置窗口视图
struct SettingsWindowView: View {
    @ObservedObject var settingsManager: SettingsManager
    @Binding var isVisible: Bool
    let closeAction: () -> Void
    
    var body: some View {
        VStack(spacing: 20) {
            Text("设置")
                .font(.title)
                .foregroundColor(ThemeColors.textPrimary)
                .padding(.top, 10)
            
            // API密钥设置
            VStack(alignment: .leading, spacing: 8) {
                Text("API 密钥")
                    .font(.headline)
                    .foregroundColor(ThemeColors.textPrimary)
                
                SecureField("输入API密钥", text: $settingsManager.apiKey)
                    .font(.body)
                    .padding(10)
                    .background(ThemeColors.backgroundSecondary)
                    .cornerRadius(8)
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(ThemeColors.border, lineWidth: 1)
                    )
                
                Text("用于调用Moonshot AI API的密钥")
                    .font(.caption)
                    .foregroundColor(ThemeColors.textSecondary)
            }
            
            Spacer()
            
            // 底部按钮
            HStack(spacing: 15) {
                Spacer()
                
                Button(action: {
                    closeAction()
                }) {
                    Text("取消")
                        .font(.headline)
                        .foregroundColor(ThemeColors.textPrimary)
                        .padding(.horizontal, 24).padding(.vertical, 12)
                        .background(ThemeColors.backgroundSecondary)
                        .cornerRadius(10)
                }
                .buttonStyle(PlainButtonStyle())
                
                Button(action: {
                    settingsManager.saveSettings()
                    closeAction()
                }) {
                    Text("保存")
                        .font(.headline)
                        .foregroundColor(.white)
                        .padding(.horizontal, 24).padding(.vertical, 12)
                        .background(ThemeColors.primary)
                        .cornerRadius(10)
                        .shadow(color: ThemeColors.primary.opacity(0.3), radius: 3, x: 0, y: 2)
                }
                .buttonStyle(PlainButtonStyle())
            }
            .padding(.bottom, 20)
        }
        .padding(30)
        .frame(width: 400, height: 300)
        .background(ThemeColors.background)
        .cornerRadius(16)
        .shadow(color: Color.black.opacity(0.2), radius: 10, x: 0, y: 5)
        .padding()
    }
}