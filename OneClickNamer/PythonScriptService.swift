import Foundation

/// Python脚本调用服务
class PythonScriptService {
    
    /// 单例实例
    static let shared = PythonScriptService()
    
    /// 调用Python脚本生成文件名
    /// - Parameter filePath: 文件路径
    /// - Returns: 生成的文件名或nil
    func generateFileName(from filePath: String) async throws -> String? {
        // 直接使用用户指定的脚本绝对路径（开发环境硬编码）
        let scriptPath = "/Users/huangsong21/Downloads/Coding/Xcode/OneClickNamer/OneClickNamer/Python/pythonAPI.py"
        guard FileManager.default.fileExists(atPath: scriptPath) else {
            print("❌ 找不到Python脚本文件: \(scriptPath)")
            return nil
        }
        
        print("📍 Python脚本路径: \(scriptPath)")
        print("📁 输入文件路径: \(filePath)")
        
        // 检查文件是否存在
        guard FileManager.default.fileExists(atPath: filePath) else {
            print("❌ 输入文件不存在: \(filePath)")
            return nil
        }
        
        // 构建命令
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/python3")
        process.arguments = [scriptPath, filePath]
        
        // 设置输出管道
        let outputPipe = Pipe()
        let errorPipe = Pipe()
        process.standardOutput = outputPipe
        process.standardError = errorPipe
        
        print("🔄 开始执行Python脚本...")
        
        do {
            // 启动进程
            try process.run()
            
            // 等待完成
            process.waitUntilExit()
            
            // 读取输出
            let outputData = outputPipe.fileHandleForReading.readDataToEndOfFile()
            let errorData = errorPipe.fileHandleForReading.readDataToEndOfFile()
            
            let output = String(data: outputData, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            let error = String(data: errorData, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            
            print("📤 Python输出: \(output)")
            if !error.isEmpty {
                print("⚠️ Python错误: \(error)")
            }
            
            // 检查返回码
            if process.terminationStatus == 0 {
                // 成功，返回生成的文件名
                if !output.isEmpty {
                    print("✅ Python脚本执行成功，生成的文件名: \(output)")
                    return output
                } else {
                    print("⚠️ Python脚本返回空结果")
                    return nil
                }
            } else {
                // 失败
                print("❌ Python脚本执行失败，返回码: \(process.terminationStatus)")
                return nil
            }
            
        } catch {
            print("❌ 执行Python脚本时出错: \(error)")
            return nil
        }
    }
    
    /// 私有初始化方法，确保单例模式
    private init() {}
}