import Foundation

/// 提示词配置类，用于管理所有AI提示词
class PromptConfig {
    /// 单例实例
    static let shared = PromptConfig()
    
    /// 获取当前日期的8位数字格式（YYYYMMDD）
    private var currentDateString: String {
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyyMMdd"
        return dateFormatter.string(from: Date())
    }
    
    /// 从文件生成文件名的系统提示词
    var generateFileNameSystemPrompt: String {
        guard let prompt = loadPromptFromFile(filename: "SystemPrompt.md") else {
            return "我是一个专业的法律文件命名助手。"
        }
        return prompt.replacingOccurrences(of: "{{CURRENT_DATE}}", with: currentDateString)
    }
    
    /// 从内容生成文件名的用户提示词
    func generateFileNameUserPrompt(content: String) -> String {
        guard let prompt = loadPromptFromFile(filename: "UserPrompt.md") else {
            return "文件内容：\\(content)"
        }
        return prompt
            .replacingOccurrences(of: "{{FILE_CONTENT}}", with: content)
            .replacingOccurrences(of: "{{CURRENT_DATE}}", with: currentDateString)
    }
    
    /// 从Markdown文件加载提示词
    private func loadPromptFromFile(filename: String) -> String? {
        // 获取应用bundle中的文件路径
        guard let filePath = Bundle.main.path(forResource: filename, ofType: nil) else {
            print("❌ 找不到文件: \\(filename)")
            return nil
        }
        
        do {
            let content = try String(contentsOfFile: filePath, encoding: .utf8)
            return content
        } catch {
            print("❌ 读取文件失败: \\(error)")
            return nil
        }
    }
    
    /// 私有初始化方法，确保单例模式
    private init() {}
}
