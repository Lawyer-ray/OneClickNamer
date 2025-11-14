import Foundation
import SwiftUI

/// 调试日志管理器，用于记录API请求和响应
class DebugManager: ObservableObject {
    static let shared = DebugManager()
    
    @Published var logs: [DebugLog] = []
    @Published var isDebugWindowVisible = false
    
    private init() {}
    
    /// 添加调试日志
    func addLog(_ type: DebugLog.LogType, title: String, content: String) {
        let log = DebugLog(type: type, title: title, content: content, timestamp: Date())
        DispatchQueue.main.async {
            self.logs.append(log)
            print("[Debug] \(type.rawValue) - \(title)\n\(content)")
            // 限制日志数量，避免内存溢出
            if self.logs.count > 1000 {
                self.logs.removeFirst(self.logs.count - 1000)
            }
        }
    }
    
    /// 记录API请求
    func logAPIRequest(_ url: String, method: String, headers: [String: String], body: String) {
        let headerString = headers.map { "\($0.key): \($0.value)" }.joined(separator: "\n")
        let content = """
        URL: \(url)
        Method: \(method)
        Headers:
        \(headerString)
        Body:
        \(body)
        """
        addLog(.request, title: "API Request", content: content)
    }
    
    /// 记录API响应
    func logAPIResponse(_ url: String, statusCode: Int, response: String, error: String? = nil) {
        var content = """
        URL: \(url)
        Status Code: \(statusCode)
        Response:
        \(response)
        """
        
        if let error = error {
            content += "\nError: \(error)"
        }
        
        let logType: DebugLog.LogType = (statusCode >= 200 && statusCode < 300) ? .response : .error
        addLog(logType, title: "API Response", content: content)
    }
    
    /// 记录文件处理信息
    func logFileProcessing(_ message: String, fileName: String) {
        let content = "文件: \(fileName)\n信息: \(message)"
        addLog(.info, title: "文件处理", content: content)
    }
    
    /// 清空日志
    func clearLogs() {
        DispatchQueue.main.async {
            self.logs.removeAll()
        }
    }
}

/// 调试日志模型
struct DebugLog: Identifiable, Hashable {
    let id = UUID()
    let type: LogType
    let title: String
    let content: String
    let timestamp: Date
    
    // 实现Hashable协议
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
        hasher.combine(title)
        hasher.combine(content)
        hasher.combine(timestamp)
    }
    
    static func == (lhs: DebugLog, rhs: DebugLog) -> Bool {
        lhs.id == rhs.id &&
        lhs.title == rhs.title &&
        lhs.content == rhs.content &&
        lhs.timestamp == rhs.timestamp
    }
    
    enum LogType: String {
        case request = "请求"
        case response = "响应"
        case error = "错误"
        case info = "信息"
        case warning = "警告"
        
        var color: Color {
            switch self {
            case .request: return .blue
            case .response: return .green
            case .error: return .red
            case .info: return .gray
            case .warning: return .orange
            }
        }
        
        var icon: String {
            switch self {
            case .request: return "arrow.up.circle.fill"
            case .response: return "arrow.down.circle.fill"
            case .error: return "exclamationmark.triangle.fill"
            case .info: return "info.circle.fill"
            case .warning: return "exclamationmark.circle.fill"
            }
        }
    }
    
    var formattedTime: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss.SSS"
        return formatter.string(from: timestamp)
    }
}
