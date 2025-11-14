import SwiftUI
import Foundation

// 文件项目结构体
struct FileItem: Identifiable, Hashable {
    let id = UUID()
    let url: URL
    var newFileName: String = ""
    var isEditing: Bool = false // 编辑状态标志
    var isValid: Bool = false // 文件名有效性标志
    var isProcessing: Bool = false // 处理状态标志
    var errorMessage: String? // 错误信息
    
    // 初始化时自动生成一个临时的新文件名
    init(url: URL) {
        self.url = url
        // 初始不显示新文件名，等待API或用户编辑生成
    }
    
    // 生成临时文件名
    private func generateTemporaryName() -> String {
        // 获取文件扩展名
        let fileExtension = url.pathExtension
        let fileNameWithoutExtension = url.deletingPathExtension().lastPathComponent
        
        if !fileExtension.isEmpty {
            return "新_\(fileNameWithoutExtension).\(fileExtension)"
        } else {
            return "新_\(fileNameWithoutExtension)"
        }
    }
    
    // 验证文件名是否有效
    func validateFileName() -> Bool {
        // 检查文件名是否为空
        if newFileName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return false
        }
        
        // 检查文件名是否包含非法字符（macOS系统保留字符）
        let invalidCharacters = CharacterSet(charactersIn: "/\\:*?\"<>|")
        return newFileName.rangeOfCharacter(from: invalidCharacters) == nil
    }
    
    // 协议实现
    static func == (lhs: FileItem, rhs: FileItem) -> Bool {
        lhs.id == rhs.id
    }
    
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}

// 文件操作管理器
class FileOperationManager: ObservableObject {
    @Published var droppedFileItems: [FileItem] = []
    @Published var isProcessingFiles: Bool = false
    @Published var processingMessage: String = ""
    
    // 并发控制
    private let maxConcurrentTasks = 2
    private var activeTasks: Set<UUID> = []
    private var pendingTasks: [FileItem] = []

    // 诊断用公开只读指标
    var activeTaskCountExposed: Int { activeTasks.count }
    var pendingTaskCountExposed: Int { pendingTasks.count }
    
    // 清空所有文件
    func clearAllFiles() {
        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
            droppedFileItems.removeAll()
            activeTasks.removeAll()
            pendingTasks.removeAll()
        }
    }
    
    // 删除单个文件
    func removeFile(item: FileItem) {
        if let index = droppedFileItems.firstIndex(where: { $0.id == item.id }) {
            droppedFileItems.remove(at: index)
            activeTasks.remove(item.id)
            pendingTasks.removeAll { $0.id == item.id }
            // 如果删除后文件列表为空，恢复到初始状态
            if droppedFileItems.isEmpty {
                isProcessingFiles = false
                processingMessage = ""
            }
        }
    }
    
    // 移除单个文件
    func removeFileItem(id: UUID) {
        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
            droppedFileItems.removeAll { $0.id == id }
            activeTasks.remove(id)
            pendingTasks.removeAll { $0.id == id }
        }
    }
    
    // 添加文件并开始处理
    func addAndProcessFile(url: URL, apiService: MoonshotService?, logger: LogStore) async {
        let newFileItem = FileItem(url: url)
        
        // 在主线程更新UI
        await MainActor.run { [weak self] in
            guard let self = self else { return }
            
            // 检查是否已经添加了相同的文件
            if !self.droppedFileItems.contains(where: { $0.url == url }) {
                withAnimation(.spring(response: 0.6, dampingFraction: 0.8)) {
                    self.droppedFileItems.append(newFileItem)
                }
                
                // 添加到待处理队列
                self.pendingTasks.append(newFileItem)
            }
        }
        
        // 开始处理队列中的下一个文件
        await processNextFile(apiService: apiService, logger: logger)
    }
    
    // 处理队列中的下一个文件
    private func processNextFile(apiService: MoonshotService?, logger: LogStore) async {
        await MainActor.run { [weak self] in
            guard let self = self, activeTasks.count < maxConcurrentTasks, !pendingTasks.isEmpty else {
                return
            }
            
            let nextFileItem = pendingTasks.removeFirst()
            activeTasks.insert(nextFileItem.id)
            
            Task { [weak self] in
                guard let self = self else { return }
                
                // 处理文件
                await self.processFile(fileItem: nextFileItem, apiService: apiService, logger: logger)
                
                // 处理完成后，移除活动任务并处理下一个
                await MainActor.run { [weak self] in
                    guard let strongSelf = self else { return }
                    strongSelf.activeTasks.remove(nextFileItem.id)
                    strongSelf.isProcessingFiles = strongSelf.activeTasks.count > 0
                }
                
                // 继续处理队列中的下一个文件
                await self.processNextFile(apiService: apiService, logger: logger)
            }
        }
    }
    
    // 处理单个文件
    private func processFile(fileItem: FileItem, apiService: MoonshotService?, logger: LogStore) async {
        // 更新处理状态
        await MainActor.run { [weak self] in
            self?.updateFileProcessingStatus(fileItem: fileItem, isProcessing: true, message: "正在分析文件内容...")
            self?.isProcessingFiles = true
        }
        
        logger.append("🚀 开始处理文件: \(fileItem.url.lastPathComponent)")
        DebugManager.shared.logFileProcessing("开始处理文件", fileName: fileItem.url.lastPathComponent)
        
        // 尝试使用API生成文件名，如果失败则使用本地生成方案
        let generatedName: String
        
        if let apiService = apiService {
            do {
                // 检查是否使用Python脚本
                if SettingsManager.shared.usePythonScript {
                    // 使用Python脚本生成文件名
                    logger.append("🐍 尝试使用Python脚本生成文件名...")
                    DebugManager.shared.logFileProcessing("尝试使用Python脚本生成文件名", fileName: fileItem.url.lastPathComponent)
                    generatedName = try await apiService.generateFileNameFromPythonScript(fileURL: fileItem.url)
                    logger.append("📝 Python脚本生成结果: \(generatedName)")
                    DebugManager.shared.logFileProcessing("Python脚本生成成功，结果: \(generatedName)", fileName: fileItem.url.lastPathComponent)
                } else {
                    // 使用Moonshot API生成文件名
                    logger.append("🤖 尝试使用Moonshot API生成文件名...")
                    DebugManager.shared.logFileProcessing("尝试使用Moonshot API生成文件名", fileName: fileItem.url.lastPathComponent)
                    generatedName = try await apiService.generateFileNameFromFile(fileURL: fileItem.url)
                    logger.append("📝 API生成结果: \(generatedName)")
                    DebugManager.shared.logFileProcessing("API生成成功，结果: \(generatedName)", fileName: fileItem.url.lastPathComponent)
                }
            } catch {
                logger.append("⚠️ API调用失败，使用本地生成方案: \(error.localizedDescription)")
                DebugManager.shared.logFileProcessing("API调用失败，使用本地生成方案: \(error.localizedDescription)", fileName: fileItem.url.lastPathComponent)
                // API调用失败，使用本地文件名生成
                generatedName = generateLocalFileName(for: fileItem.url)
            }
        } else {
            logger.append("ℹ️ API服务未初始化，使用本地生成方案")
            DebugManager.shared.logFileProcessing("API服务未初始化，使用本地生成方案", fileName: fileItem.url.lastPathComponent)
            // API服务未初始化，使用本地文件名生成
            generatedName = generateLocalFileName(for: fileItem.url)
        }
        
        // 清理响应并获取最终文件名
        let cleanedFileName = generatedName.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines)
        let fileExtension = fileItem.url.pathExtension
        let fullFileName = fileExtension.isEmpty ? cleanedFileName : "\(cleanedFileName).\(fileExtension)"
        
        logger.append("📝 最终文件名: \(fullFileName)")
        DebugManager.shared.logFileProcessing("生成最终文件名: \(fullFileName)", fileName: fileItem.url.lastPathComponent)
        
        // 更新UI
        await MainActor.run { [weak self] in
            self?.updateFileItemName(fileItem: fileItem, newFileName: fullFileName)
            if let activeCount = self?.activeTasks.count {
                self?.isProcessingFiles = activeCount > 0
            } else {
                self?.isProcessingFiles = false
            }
        }
    }
    
    // 本地文件名生成方法
    private func generateLocalFileName(for fileURL: URL) -> String {
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyyMMdd_HHmmss"
        let timestamp = dateFormatter.string(from: Date())
        
        // 获取原始文件名（不含扩展名）
        let originalName = fileURL.deletingPathExtension().lastPathComponent
        
        // 组合新文件名
        return "\(originalName)_\(timestamp)"
    }
    
    // 更新文件处理状态
    private func updateFileProcessingStatus(fileItem: FileItem, isProcessing: Bool, message: String) {
        guard let index = droppedFileItems.firstIndex(where: { $0.id == fileItem.id }) else { return }
        
        withAnimation(.easeInOut) {
            droppedFileItems[index].isProcessing = isProcessing
            if isProcessing {
                droppedFileItems[index].errorMessage = nil
            }
        }
        
        if isProcessing {
            processingMessage = message
        }
        objectWillChange.send()
    }
    
    // 更新文件项名称
    private func updateFileItemName(fileItem: FileItem, newFileName: String) {
        var targetIndex: Int?
        if let idx = droppedFileItems.firstIndex(where: { $0.id == fileItem.id }) {
            targetIndex = idx
        } else if let idx = droppedFileItems.firstIndex(where: { $0.url == fileItem.url }) {
            targetIndex = idx
        }
        guard let index = targetIndex else { return }
        
        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
            droppedFileItems[index].newFileName = newFileName
            droppedFileItems[index].isProcessing = false
            droppedFileItems[index].isValid = true
        }
        // 强制刷新绑定视图
        droppedFileItems = droppedFileItems.map { $0 }
        objectWillChange.send()
    }
    
    // 更新文件项错误
    private func updateFileItemError(fileItem: FileItem, errorMessage: String) {
        guard let index = droppedFileItems.firstIndex(where: { $0.id == fileItem.id }) else { return }
        
        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
            droppedFileItems[index].newFileName = "处理失败"
            droppedFileItems[index].isProcessing = false
            droppedFileItems[index].isValid = false
            droppedFileItems[index].errorMessage = errorMessage
        }
        objectWillChange.send()
    }
    
    // 更新文件名并验证
    func updateFileName(fileItem: FileItem, newName: String) -> Bool {
        guard let index = droppedFileItems.firstIndex(where: { $0.id == fileItem.id }) else { return false }
        
        // 创建临时FileItem来验证文件名
        var tempItem = FileItem(url: fileItem.url)
        tempItem.newFileName = newName
        let isValid = tempItem.validateFileName()
        
        withAnimation(.easeInOut) {
            droppedFileItems[index].newFileName = newName
            droppedFileItems[index].isValid = isValid
            if isValid {
                droppedFileItems[index].isProcessing = false
                droppedFileItems[index].errorMessage = nil
            }
        }
        objectWillChange.send()
        
        return isValid
    }
    
    // 检查并请求目录权限 - 自动授予最大权限
    private func checkAndRequestPermission(for directoryURL: URL) -> Bool {
        let fileManager = FileManager.default
        let directoryPath = directoryURL.path
        let didAccess = directoryURL.startAccessingSecurityScopedResource()
        
        if fileManager.isWritableFile(atPath: directoryPath) {
            if didAccess { directoryURL.stopAccessingSecurityScopedResource() }
            return true
        }
        
        let tempFileURL = directoryURL.appendingPathComponent(".oneclicknamer_temp_\(UUID().uuidString)")
        do {
            try "".write(to: tempFileURL, atomically: true, encoding: .utf8)
            try fileManager.removeItem(at: tempFileURL)
            DebugManager.shared.logFileProcessing("✅ 目录实际可写: \(directoryPath)", fileName: directoryPath)
            if didAccess { directoryURL.stopAccessingSecurityScopedResource() }
            return true
        } catch {
            DebugManager.shared.logFileProcessing("❌ 目录无写入权限: \(error.localizedDescription)", fileName: directoryPath)
            if didAccess { directoryURL.stopAccessingSecurityScopedResource() }
            return false
        }
    }
    
    // 显示权限请求对话框 - 现在自动处理，不显示用户提示
    private func showPermissionRequest(for directoryPath: String) {
        DispatchQueue.main.async {
            DebugManager.shared.logFileProcessing("请求目录访问授权: \(directoryPath)", fileName: directoryPath)
            let panel = NSOpenPanel()
            panel.message = "请选择需要写入的目标目录以授权访问"
            panel.canChooseDirectories = true
            panel.canChooseFiles = false
            panel.allowsMultipleSelection = false
            panel.directoryURL = URL(fileURLWithPath: directoryPath)
            if panel.runModal() == .OK, let url = panel.url {
                let didAccess = url.startAccessingSecurityScopedResource()
                if didAccess {
                    DebugManager.shared.logFileProcessing("✅ 已授权目录访问: \(url.path)", fileName: directoryPath)
                    url.stopAccessingSecurityScopedResource()
                } else {
                    DebugManager.shared.logFileProcessing("❌ 无法获取目录的安全域访问: \(url.path)", fileName: directoryPath)
                }
            } else {
                DebugManager.shared.logFileProcessing("❌ 用户未授权目录访问", fileName: directoryPath)
            }
        }
    }
    
    // 重命名所有文件
    func renameAllFiles() -> (success: Int, error: Int, messages: [String]) {
        var successCount = 0
        var errorCount = 0
        var errorMessages: [String] = []
        
        DebugManager.shared.logFileProcessing("开始重命名文件，共\(droppedFileItems.count)个文件", fileName: "")
        
        // 预先检查权限问题
        var permissionIssues: [String: String] = [:]
        for item in droppedFileItems {
            let directoryURL = item.url.deletingLastPathComponent()
            let directoryPath = directoryURL.path
            
            if !checkAndRequestPermission(for: directoryURL) {
                permissionIssues[directoryPath] = "目录无写入权限"
            }
        }
        
        // 如果有权限问题，仅记录并继续处理其他文件，不再弹窗授权
        if !permissionIssues.isEmpty {
            let uniquePaths = Array(Set(permissionIssues.keys))
            for path in uniquePaths {
                let errorMsg = "目录无写入权限: \(path)"
                errorMessages.append(errorMsg)
                errorCount += 1
                DebugManager.shared.logFileProcessing(errorMsg, fileName: "")
            }
        }
        
        for item in droppedFileItems {
            let directoryURL = item.url.deletingLastPathComponent()
            let didAccessDirectory = directoryURL.startAccessingSecurityScopedResource()
            // 检查文件名是否有效
            if !item.isValid || item.newFileName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                let errorMsg = "文件名无效: \(item.url.lastPathComponent)"
                errorMessages.append(errorMsg)
                errorCount += 1
                DebugManager.shared.logFileProcessing(errorMsg, fileName: item.url.lastPathComponent)
                if didAccessDirectory { directoryURL.stopAccessingSecurityScopedResource() }
                continue
            }
            
            // 构建新文件URL
            let newFileName = sanitizeFileName(item.newFileName)
            let newURL = item.url.deletingLastPathComponent().appendingPathComponent(newFileName)
            
            // 检查目标文件是否已存在
            if FileManager.default.fileExists(atPath: newURL.path) {
                let errorMsg = "文件已存在: \(newURL.lastPathComponent)"
                errorMessages.append(errorMsg)
                errorCount += 1
                DebugManager.shared.logFileProcessing(errorMsg, fileName: item.url.lastPathComponent)
                if didAccessDirectory { directoryURL.stopAccessingSecurityScopedResource() }
                continue
            }
            
            // 若新旧文件名相同，视为成功跳过
            if item.url.lastPathComponent == newFileName {
                successCount += 1
                DebugManager.shared.logFileProcessing("文件名相同，跳过重命名: \(newFileName)", fileName: item.url.lastPathComponent)
                continue
            }
            
            // 检查文件权限
            let fileManager = FileManager.default
            let directoryPath = item.url.deletingLastPathComponent().path
            
            do {
                // 检查目录是否可写 - 增强权限检查
                let directoryURL = item.url.deletingLastPathComponent()
                
                // 首先检查目录是否存在
                var isDirectory: ObjCBool = false
                let directoryExists = fileManager.fileExists(atPath: directoryPath, isDirectory: &isDirectory)
                
                if !directoryExists {
                    let errorMsg = "目录不存在: \(directoryPath)"
                    errorMessages.append(errorMsg)
                    errorCount += 1
                    DebugManager.shared.logFileProcessing(errorMsg, fileName: item.url.lastPathComponent)
                    if didAccessDirectory { directoryURL.stopAccessingSecurityScopedResource() }
                    continue
                }
                
                if !isDirectory.boolValue {
                    let errorMsg = "路径不是目录: \(directoryPath)"
                    errorMessages.append(errorMsg)
                    errorCount += 1
                    DebugManager.shared.logFileProcessing(errorMsg, fileName: item.url.lastPathComponent)
                    if didAccessDirectory { directoryURL.stopAccessingSecurityScopedResource() }
                    continue
                }
                
                // 检查写入权限
                if !fileManager.isWritableFile(atPath: directoryPath) {
                    let errorMsg = "目录无写入权限: \(directoryPath)\n\n解决方案:\n1. 选择其他有写入权限的目录\n2. 修改当前目录权限\n3. 以管理员身份运行应用"
                    errorMessages.append(errorMsg)
                    errorCount += 1
                    DebugManager.shared.logFileProcessing("目录无写入权限: \(directoryPath)", fileName: item.url.lastPathComponent)
                    if didAccessDirectory { directoryURL.stopAccessingSecurityScopedResource() }
                    continue
                }
                
                // 检查源文件是否存在且可读
                if !fileManager.fileExists(atPath: item.url.path) {
                    let errorMsg = "源文件不存在: \(item.url.path)"
                    errorMessages.append(errorMsg)
                    errorCount += 1
                    DebugManager.shared.logFileProcessing(errorMsg, fileName: item.url.lastPathComponent)
                    if didAccessDirectory { directoryURL.stopAccessingSecurityScopedResource() }
                    continue
                }
                
                if !fileManager.isReadableFile(atPath: item.url.path) {
                    let errorMsg = "源文件无读取权限: \(item.url.path)"
                    errorMessages.append(errorMsg)
                    errorCount += 1
                    DebugManager.shared.logFileProcessing(errorMsg, fileName: item.url.lastPathComponent)
                    if didAccessDirectory { directoryURL.stopAccessingSecurityScopedResource() }
                    continue
                }
                
                // 尝试重命名文件
                try fileManager.moveItem(at: item.url, to: newURL)
                successCount += 1
                DebugManager.shared.logFileProcessing("文件重命名成功: \(item.url.lastPathComponent) -> \(newFileName)", fileName: item.url.lastPathComponent)
                // 释放安全域访问
                item.url.stopAccessingSecurityScopedResource()
                if didAccessDirectory { directoryURL.stopAccessingSecurityScopedResource() }
                
            } catch {
                let errorMsg = "重命名失败: \(error.localizedDescription)"
                errorMessages.append(errorMsg)
                errorCount += 1
                DebugManager.shared.logFileProcessing(errorMsg, fileName: item.url.lastPathComponent)
                // 释放安全域访问
                item.url.stopAccessingSecurityScopedResource()
                if didAccessDirectory { directoryURL.stopAccessingSecurityScopedResource() }
            }
        }
        
        DebugManager.shared.logFileProcessing("重命名完成: 成功\(successCount)个, 失败\(errorCount)个", fileName: "")
        
        return (successCount, errorCount, errorMessages)
    }
    
    // 显示成功消息
    internal func showSuccessMessage(message: String) {
        DispatchQueue.main.async {
            let alert = NSAlert()
            alert.messageText = "成功"
            alert.informativeText = message
            alert.addButton(withTitle: "确定")
            alert.alertStyle = .informational
            if let window = NSApplication.shared.keyWindow {
                alert.beginSheetModal(for: window) { _ in }
            } else {
                alert.runModal()
            }
        }
    }
    
    // 显示错误消息
    internal func showErrorMessage(message: String) {
        DispatchQueue.main.async {
            let alert = NSAlert()
            alert.messageText = "错误"
            alert.informativeText = message
            alert.addButton(withTitle: "确定")
            alert.alertStyle = .critical
            if let window = NSApplication.shared.keyWindow {
                alert.beginSheetModal(for: window) { _ in }
            } else {
                alert.runModal()
            }
        }
    }
    // 清理非法字符，确保文件名合法
    private func sanitizeFileName(_ name: String) -> String {
        let invalidCharacters = CharacterSet(charactersIn: "/\\:*?\"<>|")
        let components = name.components(separatedBy: invalidCharacters)
        var sanitized = components.joined(separator: "_")
        // 去掉首尾空格
        sanitized = sanitized.trimmingCharacters(in: .whitespacesAndNewlines)
        // 防止空文件名
        if sanitized.isEmpty { sanitized = "未命名" }
        return sanitized
    }
}
