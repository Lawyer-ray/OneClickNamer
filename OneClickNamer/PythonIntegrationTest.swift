import Foundation

/// 测试Python脚本集成
class PythonIntegrationTest {
    
    static func testPythonScript() async {
        print("🧪 开始测试Python脚本集成...")
        
        // 测试文件路径 - 使用一个示例PDF文件
        let testFilePath = "/Users/huangsong21/Downloads/Coding/back-end/AutoLaw/autoLawSuit/王持松_交纳诉讼费用通知书.pdf"
        
        // 检查测试文件是否存在
        guard FileManager.default.fileExists(atPath: testFilePath) else {
            print("❌ 测试文件不存在: \(testFilePath)")
            print("请确保提供有效的PDF文件路径进行测试")
            return
        }
        
        let fileURL = URL(fileURLWithPath: testFilePath)
        
        do {
            print("📁 测试文件: \(fileURL.lastPathComponent)")
            
            // 调用Python脚本
            guard let result = try await PythonScriptService.shared.generateFileName(from: testFilePath) else {
                print("❌ Python脚本返回空结果")
                return
            }
            
            print("✅ Python脚本执行成功!")
            print("📋 生成的文件名: \(result)")
            
            // 验证结果格式
            if result.contains("交纳诉讼费用通知书") && result.contains("案件") && result.contains("收") {
                print("✅ 结果格式验证通过")
            } else {
                print("⚠️ 结果格式可能不符合预期")
            }
            
        } catch {
            print("❌ 测试失败: \(error.localizedDescription)")
        }
    }
    
    /// 运行测试的静态方法（供外部调用）
    static func runTest() {
        Task {
            await testPythonScript()
        }
    }
}