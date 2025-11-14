import Foundation
import SwiftUI

// 日志存储类
class LogStore: ObservableObject {
    @Published var logs: [String] = []
    
    // 单例实例
    static let shared = LogStore()
    
    // 私有初始化器
    private init() {
        // 添加启动日志
        append("🎉 应用启动成功")
    }
    
    // 添加日志
    func append(_ message: String) {
        DispatchQueue.main.async {
            // 创建新的日志条目
            let dateFormatter = DateFormatter()
            dateFormatter.dateFormat = "HH:mm:ss"
            let timeString = dateFormatter.string(from: Date())
            let logEntry = "[\(timeString)] \(message)"
            
            // 添加到日志列表
            self.logs.append(logEntry)
            
            // 保持日志数量在限制内
            if self.logs.count > 100 {
                self.logs.removeFirst()
            }
        }
    }
    
    // 清空所有日志
    func clearAll() {
        DispatchQueue.main.async {
            self.logs.removeAll()
        }
    }
}