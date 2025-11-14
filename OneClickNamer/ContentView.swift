import SwiftUI
import UniformTypeIdentifiers
import Foundation
import AppKit

// 主视图
struct ContentView: View {
    // 文件操作管理器
    @StateObject private var fileOperationManager = FileOperationManager()
    
    // 设置管理器
    @StateObject private var settingsManager = SettingsManager()
    
    // API服务
    @State private var apiService: MoonshotService?
    
    // 配置窗口相关状态
    @State private var isSettingsWindowVisible: Bool = false
    
    // 模态视图的淡入淡出效果
    @State private var modalOpacity: Double = 0
    
    // 日志管理器
    @State private var logger = LogStore.shared
    
    // 界面状态
    @State private var isLoading: Bool = false
    @State private var lastError: String? = nil
    
    var body: some View {
        ZStack {
            // 主背景
            ThemeColors.background.edgesIgnoringSafeArea(.all)
            
            // 配置模态窗口
            if isSettingsWindowVisible {
                // 半透明背景
                Color.black.opacity(0.5)
                    .edgesIgnoringSafeArea(.all)
                    .opacity(modalOpacity)
                    .onTapGesture {
                        // 点击背景关闭模态窗口
                        closeSettingsWindow()
                    }
                
                // 设置窗口内容
                SettingsWindowView(settingsManager: settingsManager, isVisible: $isSettingsWindowVisible) {
                    closeSettingsWindow()
                }
                .padding()
                .scaleEffect(modalOpacity == 1 ? 1 : 0.95)
                .opacity(modalOpacity)
                .transition(.scale)
                .zIndex(1) // 确保在半透明背景之上
            }
            
            VStack {
                // 标题区域 - 居中显示
                TitleSection()
                    .padding(.top, 10)
                
                // 错误提示横幅
                if let error = lastError {
                    LegacyErrorBanner(message: error, onDismiss: { lastError = nil })
                }
                
                // 主要内容区域 - 简化布局
                VStack(spacing: 20) {
                    // 拖放区域
                    DropZoneView(
                        fileOperationManager: fileOperationManager,
                        apiService: apiService,
                        logger: logger,
                        onError: { errorMessage in
                            lastError = errorMessage
                            
                            // 如果错误是API未初始化，自动打开设置窗口
                            if errorMessage.contains("API服务未初始化") {
                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                                    toggleSettingsWindow()
                                }
                            }
                        }
                    )
                    .padding(.horizontal, 20)
                }
                
                // 底部区域 - 包含操作按钮和配置按钮
                VStack(spacing: 0) {
                    // 底部按钮区域 - macOS风格布局
                    Divider()
                        .background(Color.secondary.opacity(0.2))
                    
                    HStack(spacing: 12) {
                        Spacer()
                        
                        Button(action: {
                            toggleSettingsWindow()
                        }) {
                            HStack(spacing: 6) {
                                Image(systemName: "gear")
                                    .font(.system(size: 13))
                                Text("设置")
                                    .font(.system(size: 14))
                            }
                            .foregroundColor(ThemeColors.textPrimary)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(ThemeColors.backgroundSecondary)
                            .cornerRadius(6)
                            .overlay(
                                RoundedRectangle(cornerRadius: 6)
                                    .stroke(Color.secondary.opacity(0.3), lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)
                        .help("打开设置 (⌘,)")
                        .disabled(fileOperationManager.isProcessingFiles)
                        
                        Button(action: {
                            if apiService == nil {
                                lastError = "API服务未初始化，请先设置API Key"
                                toggleSettingsWindow()
                            } else if !fileOperationManager.droppedFileItems.isEmpty {
                                let result = fileOperationManager.renameAllFiles()
                                
                                if result.error > 0 {
                                    fileOperationManager.showErrorMessage(message: "重命名完成，成功: \(result.success)，失败: \(result.error)")
                                } else {
                                    fileOperationManager.showSuccessMessage(message: "所有文件重命名成功")
                                }
                            }
                        }) {
                            HStack(spacing: 6) {
                                Image(systemName: "play")
                                    .font(.system(size: 13))
                                Text("运行")
                                    .font(.system(size: 14))
                                    .fontWeight(.medium)
                            }
                            .foregroundColor(.white)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(apiService != nil && !fileOperationManager.droppedFileItems.isEmpty && !fileOperationManager.isProcessingFiles && fileOperationManager.droppedFileItems.allSatisfy { $0.isValid && !$0.newFileName.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines).isEmpty } ? ThemeColors.primary : Color.gray)
                            .cornerRadius(6)
                            .shadow(color: Color.black.opacity(0.1), radius: 1, x: 0, y: 1) // 轻微阴影提升层次感
                        }
                        .disabled(
                            fileOperationManager.droppedFileItems.isEmpty ||
                            fileOperationManager.isProcessingFiles ||
                            !fileOperationManager.droppedFileItems.allSatisfy { $0.isValid && !$0.newFileName.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines).isEmpty }
                        )
                        .buttonStyle(.plain)
                        .help("开始重命名文件 (⌘R)")
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(ThemeColors.backgroundSecondary)
                }
                .padding(.bottom, 10)
            }
            .frame(minWidth: 500, minHeight: 550)
            .background(ThemeColors.background)
            
            // 加载覆盖层
            if isLoading {
                LegacyLoadingOverlay()
            }
        }
        .onAppear {
            // 初始化设置管理器，从磁盘加载保存的设置
            settingsManager.loadSettings()
            
            // 初始化API服务
            if !settingsManager.apiKey.isEmpty {
                apiService = MoonshotService(apiKey: settingsManager.apiKey.trim())
            } else {
                // 首次启动时显示设置窗口
                toggleSettingsWindow()
            }
            
            // 设置通知观察者
            setupNotificationObservers()
        }
        .onDisappear {
            // 移除通知观察者
            NotificationCenter.default.removeObserver(self)
        }
        .onReceive(NotificationCenter.default.publisher(for: .SettingsUpdated)) { _ in
            updateAPIService()
        }
        .onReceive(NotificationCenter.default.publisher(for: .ToggleSettingsWindow)) { _ in
            toggleSettingsWindow()
        }
    }
    
    // 设置通知观察者
    private func setupNotificationObservers() {
        // 通知观察者已通过onReceive替代
    }
    
    // 切换设置窗口显示
    private func toggleSettingsWindow() {
        isSettingsWindowVisible.toggle()
        
        if isSettingsWindowVisible {
            // 显示模态视图动画
            withAnimation(.easeInOut(duration: 0.3)) {
                modalOpacity = 1
            }
        } else {
            closeSettingsWindow()
        }
    }
    
    // 关闭设置窗口并更新API服务
    private func closeSettingsWindow() {
        withAnimation(.easeInOut(duration: 0.2)) {
            modalOpacity = 0
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            isSettingsWindowVisible = false
            // 更新API服务
            updateAPIService()
        }
    }
    
    // 更新API服务
    private func updateAPIService() {
        if !settingsManager.apiKey.isEmpty {
            apiService = MoonshotService(apiKey: settingsManager.apiKey.trim())
            // 清除任何API相关的错误消息
            if lastError?.contains("API") ?? false {
                lastError = nil
            }
        } else {
            apiService = nil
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
                if !self.fileOperationManager.droppedFileItems.contains(where: { $0.url == url }) {
                    // 使用正确的处理方法，与拖放区域保持一致
                    Task {
                        await self.fileOperationManager.addAndProcessFile(url: url, apiService: self.apiService, logger: self.logger)
                    }
                }
            }
        }
    }
}

// 字符串扩展，用于修剪空白字符
extension String {
    func trim() -> String {
        return self.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

// 预览
struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
    }
}
