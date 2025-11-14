import Foundation
import SwiftUI

// 设置管理器
class SettingsManager: ObservableObject {
    static let shared = SettingsManager()
    @Published var apiKey: String = ""
    @Published var usePythonScript: Bool = false  // 是否使用Python脚本（默认禁用）
    @Published var pythonScriptPath: String = "/Users/huangsong21/Downloads/Coding/Xcode/OneClickNamer/OneClickNamer/Python/pythonAPI.py"
    
    // 用户默认设置键
    private let apiKeyKey = "sk-UEXw4AKnSmhouA3MhsTGpqdmqKIIn9OvQwfHOnU4UHRvm3cO"
    private let usePythonScriptKey = "OneClickNamer_UsePythonScript"
    private let pythonScriptPathKey = "OneClickNamer_PythonScriptPath"
    private let settingsVersionKey = "OneClickNamer_SettingsVersion"
    private let currentVersion = "1.0"
    
    // 初始化
    init() {
        loadSettings()
    }
    
    // 加载设置
    func loadSettings() {
        let defaults = UserDefaults.standard
        
        // 检查设置版本
        let savedVersion = defaults.string(forKey: settingsVersionKey)
        if savedVersion == nil {
            // 如果是首次运行，设置默认值
            setupDefaultSettings()
            defaults.set(currentVersion, forKey: settingsVersionKey)
        }
        
        // 加载API密钥
        if let savedAPIKey = defaults.string(forKey: apiKeyKey) {
            apiKey = savedAPIKey
        }
        
        // 加载Python脚本使用设置
        usePythonScript = defaults.bool(forKey: usePythonScriptKey)
        
        // 加载Python脚本路径
        if let savedPath = defaults.string(forKey: pythonScriptPathKey), !savedPath.isEmpty {
            pythonScriptPath = savedPath
        }
    }
    
    // 设置默认设置
    private func setupDefaultSettings() {
        // 默认禁用Python脚本
        usePythonScript = false
        pythonScriptPath = "/Users/huangsong21/Downloads/Coding/Xcode/OneClickNamer/OneClickNamer/Python/pythonAPI.py"
        apiKey = ""
    }
    
    // 保存设置
    func saveSettings() {
        let defaults = UserDefaults.standard
        
        // 保存API密钥
        defaults.set(apiKey, forKey: apiKeyKey)
        
        // 保存Python脚本使用设置
        defaults.set(usePythonScript, forKey: usePythonScriptKey)
        defaults.set(pythonScriptPath, forKey: pythonScriptPathKey)
        
        // 保存版本
        defaults.set(currentVersion, forKey: settingsVersionKey)
        
        // 同步到磁盘
        defaults.synchronize()
        
        // 通知其他组件设置已更新
        NotificationCenter.default.post(name: .SettingsUpdated, object: nil)
    }
    
    // 验证设置
    func validateSettings() -> Bool {
        // 验证API密钥是否有效
        return !apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
    
    // 清除所有设置
    func clearSettings() {
        let defaults = UserDefaults.standard
        
        // 移除所有设置项
        defaults.removeObject(forKey: apiKeyKey)
        defaults.removeObject(forKey: settingsVersionKey)
        
        // 重置内存中的设置
        apiKey = ""
        
        // 同步到磁盘
        defaults.synchronize()
        
        // 通知其他组件设置已清除
        NotificationCenter.default.post(name: .SettingsCleared, object: nil)
    }
}

// 配置全局通知扩展
extension NSNotification.Name {
    static let SettingsUpdated = NSNotification.Name("SettingsUpdated")
    static let SettingsCleared = NSNotification.Name("SettingsCleared")
    static let ToggleSettingsWindow = NSNotification.Name("ToggleSettingsWindow")
}

// 应用配置常量
struct AppConfiguration {
    static let appName = "一键重命名"
    static let appVersion = "1.0.0"
    static let appBundleIdentifier = "com.example.OneClickNamer"
    
    // API配置
    static let defaultAPIEndpoint = "https://api.moonshot.cn"
    static let defaultAPIModel = "moonshot-v1-8k"
    
    // 文件处理配置
    static let maxConcurrentTasks = 2
    static let maxFileSizeMB = 10
    
    // UI配置
    static let defaultWindowWidth: CGFloat = 600
    static let defaultWindowHeight: CGFloat = 700
    static let minWindowWidth: CGFloat = 400
    static let minWindowHeight: CGFloat = 500
}

// 错误消息配置
struct ErrorMessages {
    static let invalidAPIKey = "无效的API密钥"
    static let fileTooLarge = "文件大小超过限制（10MB）"
    static let renameFailed = "文件重命名失败"
    static let networkError = "网络连接错误"
    static let apiError = "API请求失败"
    static let invalidFileName = "文件名包含非法字符"
}

// 成功消息配置
struct SuccessMessages {
    static let renameSuccess = "文件重命名成功"
    static let settingsSaved = "设置已保存"
    static let fileCopied = "已复制到剪贴板"
}
