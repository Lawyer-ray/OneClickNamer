import Foundation

// 导入提示词配置

// Moonshot API服务
class MoonshotService {
    // API密钥
    private var apiKey: String
    
    // API基础URL
    private let baseURL = "https://api.moonshot.cn"
    
    // 初始化
    init(apiKey: String) {
        self.apiKey = apiKey
    }
    
    // 更新API密钥
    func updateApiKey(_ newApiKey: String) {
        self.apiKey = newApiKey
    }
    
    // 文件上传响应结构
    struct UploadResponse: Decodable {
        let fileId: String
        let fileName: String
        let fileSize: Int
        
        enum CodingKeys: String, CodingKey {
            case fileId = "fileId"
            case fileName = "fileName"
            case fileSize = "fileSize"
            case id
            case filename
            case bytes
            case file_id
            case size
        }
        
        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            if let fid = try? container.decode(String.self, forKey: .fileId) {
                fileId = fid
                fileName = (try? container.decode(String.self, forKey: .fileName)) ?? ""
                fileSize = (try? container.decode(Int.self, forKey: .fileSize)) ?? 0
            } else if let fid = try? container.decode(String.self, forKey: .file_id) {
                fileId = fid
                fileName = (try? container.decode(String.self, forKey: .filename)) ?? ""
                fileSize = (try? container.decode(Int.self, forKey: .size)) ?? (try? container.decode(Int.self, forKey: .bytes)) ?? 0
            } else {
                fileId = (try? container.decode(String.self, forKey: .id)) ?? ""
                fileName = (try? container.decode(String.self, forKey: .filename)) ?? ""
                fileSize = (try? container.decode(Int.self, forKey: .bytes)) ?? (try? container.decode(Int.self, forKey: .size)) ?? 0
            }
        }
    }
    
    // 聊天请求消息结构
    struct ChatMessage: Codable {
        let role: String
        let content: String
    }
    
    // 聊天请求结构
    struct ChatRequest: Encodable {
        let model: String
        let messages: [ChatMessage]
        let temperature: Double?
        let topP: Double?
    }
    
    // 聊天响应选择结构
    struct ChatChoice: Decodable {
        let message: ChatMessage
        
        // 添加CodingKeys确保正确解码
        enum CodingKeys: String, CodingKey {
            case message
        }
    }
    
    // 聊天响应结构
    struct ChatResponse: Decodable {
        let id: String
        let choices: [ChatChoice]
        let usage: [String: Int]
    }
    
    // Moonshot错误枚举
    enum MoonshotError: Error, Equatable {
        case invalidURL
        case unauthorized
        case serverError(statusCode: Int)
        case decodingError
        case noContentExtracted
        
        // 网络错误由于包含Error类型，不能直接比较，我们在Equatable实现中忽略它
        // 实际使用时，我们会单独处理网络错误
        
        // 实现Equatable协议
        static func == (lhs: MoonshotError, rhs: MoonshotError) -> Bool {
            switch (lhs, rhs) {
            case (.invalidURL, .invalidURL):
                return true
            case (.unauthorized, .unauthorized):
                return true
            case let (.serverError(code1), .serverError(code2)):
                return code1 == code2
            case (.decodingError, .decodingError):
                return true
            case (.noContentExtracted, .noContentExtracted):
                return true
            default:
                return false
            }
        }
    }
    
    // 上传文件并提取内容
    func uploadFileAndExtractContent(fileURL: URL) async throws -> String {
        // 详细的调试信息
        DebugManager.shared.logFileProcessing("=== Moonshot API 调用开始 ===", fileName: fileURL.lastPathComponent)
        DebugManager.shared.logFileProcessing("文件路径: \(fileURL.path)", fileName: fileURL.lastPathComponent)
        
        // 检查文件大小
        let fileSize = try FileManager.default.attributesOfItem(atPath: fileURL.path)[.size] as? NSNumber ?? 0
        DebugManager.shared.logFileProcessing("文件大小: \(fileSize.int64Value) bytes", fileName: fileURL.lastPathComponent)
        
        if fileSize.int64Value > 10 * 1024 * 1024 { // 10MB限制
            let error = "文件大小超过10MB限制"
            DebugManager.shared.logFileProcessing("❌ \(error)", fileName: fileURL.lastPathComponent)
            throw MoonshotError.serverError(statusCode: 413) // Payload Too Large
        }
        
        let fileName = fileURL.lastPathComponent
        let fileData = try Data(contentsOf: fileURL)
        
        DebugManager.shared.logFileProcessing("读取文件数据成功，数据大小: \(fileData.count) bytes", fileName: fileName)
        
        // 准备multipart/form-data请求
        let boundary = "Boundary-\(UUID().uuidString)"
        let uploadURL = "\(baseURL)/v1/files"
        var request = URLRequest(url: URL(string: uploadURL)!)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
        
        DebugManager.shared.logFileProcessing("API密钥状态: \(apiKey.isEmpty ? "空" : "已设置")", fileName: fileName)
        DebugManager.shared.logFileProcessing("请求URL: \(uploadURL)", fileName: fileName)
        DebugManager.shared.logFileProcessing("边界字符串: \(boundary)", fileName: fileName)
        
        var body = Data()
        
        // 添加文件数据部分
        DebugManager.shared.logFileProcessing("构建multipart请求体...", fileName: fileName)
        body.append("--\(boundary)\r\n".data(using: .utf8)!)        
        body.append("Content-Disposition: form-data; name=\"file\"; filename=\"\(fileName)\"\r\n".data(using: .utf8)!)        
        body.append("Content-Type: application/octet-stream\r\n\r\n".data(using: .utf8)!)        
        body.append(fileData)
        body.append("\r\n".data(using: .utf8)!)        
        
        // 附加purpose字段以兼容Moonshot要求
        body.append("--\(boundary)\r\n".data(using: .utf8)!)
        body.append("Content-Disposition: form-data; name=\"purpose\"\r\n\r\n".data(using: .utf8)!)
        body.append("file-extract\r\n".data(using: .utf8)!)
        
        // 结束边界
        body.append("--\(boundary)--\r\n".data(using: .utf8)!)        
        
        request.httpBody = body
        
        DebugManager.shared.logFileProcessing("请求体构建完成，大小: \(body.count) bytes", fileName: fileName)
        
        // 记录详细的API请求
        let requestHeaders = [
            "Authorization": "Bearer [HIDDEN]",
            "Content-Type": "multipart/form-data; boundary=\(boundary)",
            "Content-Length": "\(body.count)"
        ]
        
        DebugManager.shared.logAPIRequest(
            uploadURL,
            method: "POST",
            headers: requestHeaders,
            body: "文件上传请求 (文件名: \(fileName), 文件大小: \(fileSize.int64Value) bytes, 请求体大小: \(body.count) bytes)"
        )
        
        // 配置URL会话
        let configuration = URLSessionConfiguration.default
        configuration.timeoutIntervalForRequest = 30.0
        configuration.timeoutIntervalForResource = 60.0
        
        DebugManager.shared.logFileProcessing("配置URLSession，超时时间: 30秒", fileName: fileName)
        
        let session = URLSession(configuration: configuration)
        
        do {
            DebugManager.shared.logFileProcessing("发送HTTP请求...", fileName: fileName)
            let startTime = Date()
            
            let (data, response) = try await session.data(for: request)
            
            let endTime = Date()
            let duration = endTime.timeIntervalSince(startTime)
            
            DebugManager.shared.logFileProcessing("请求完成，耗时: \(String(format: "%.2f", duration))秒", fileName: fileName)
            
            guard let httpResponse = response as? HTTPURLResponse else {
                DebugManager.shared.logFileProcessing("❌ 响应不是HTTPURLResponse", fileName: fileName)
                throw MoonshotError.serverError(statusCode: 0)
            }
            
            DebugManager.shared.logFileProcessing("HTTP状态码: \(httpResponse.statusCode)", fileName: fileName)
            
            // 记录详细的API响应
            let responseString = String(data: data, encoding: .utf8) ?? "无法解析响应"
            DebugManager.shared.logAPIResponse(uploadURL, statusCode: httpResponse.statusCode, response: responseString)
            
            // 记录响应头信息
            DebugManager.shared.logFileProcessing("响应头信息:", fileName: fileName)
            for (key, value) in httpResponse.allHeaderFields {
                DebugManager.shared.logFileProcessing("  \(key): \(value)", fileName: fileName)
            }
            
            switch httpResponse.statusCode {
            case 200, 201:
                DebugManager.shared.logFileProcessing("✅ 文件上传成功，开始解析响应数据", fileName: fileName)
                // 尝试优先解码到UploadResponse，失败时回退到字典
                let uploadResponse: UploadResponse
                do {
                    uploadResponse = try JSONDecoder().decode(UploadResponse.self, from: data)
                } catch {
                    let json = try JSONSerialization.jsonObject(with: data, options: []) as? [String: Any]
                    let fid = (json?["fileId"] as? String) ?? (json?["id"] as? String) ?? ""
                    let fname = (json?["fileName"] as? String) ?? (json?["filename"] as? String) ?? fileName
                    let fbytes = (json?["fileSize"] as? Int) ?? (json?["bytes"] as? Int) ?? fileData.count
                    let assembled: [String: Any] = [
                        "fileId": fid,
                        "fileName": fname,
                        "fileSize": fbytes
                    ]
                    let assembledData = try JSONSerialization.data(withJSONObject: assembled, options: [])
                    uploadResponse = try JSONDecoder().decode(UploadResponse.self, from: assembledData)
                }
                DebugManager.shared.logFileProcessing("文件上传成功，文件ID: \(uploadResponse.fileId)", fileName: fileName)
                
                // 使用fileId提取内容
                DebugManager.shared.logFileProcessing("开始提取文件内容，文件ID: \(uploadResponse.fileId)", fileName: fileName)
                let content = try await getFileContent(fileId: uploadResponse.fileId)
                DebugManager.shared.logFileProcessing("=== Moonshot API 调用完成 ===", fileName: fileName)
                return content
                
            case 401:
                DebugManager.shared.logFileProcessing("❌ 未授权 (401)，请检查API密钥", fileName: fileName)
                throw MoonshotError.unauthorized
                
            case 404:
                DebugManager.shared.logFileProcessing("❌ 未找到 (404)，API端点可能已更改", fileName: fileName)
                throw MoonshotError.serverError(statusCode: 404)
                
            case 413:
                DebugManager.shared.logFileProcessing("❌ 文件太大 (413)", fileName: fileName)
                throw MoonshotError.serverError(statusCode: 413)
                
            case 429:
                DebugManager.shared.logFileProcessing("❌ 请求太频繁 (429)，请稍后再试", fileName: fileName)
                throw MoonshotError.serverError(statusCode: 429)
                
            default:
                let bodyStr = String(data: data, encoding: .utf8) ?? "<无响应体>"
                DebugManager.shared.logFileProcessing("❌ 服务器错误 (状态码: \(httpResponse.statusCode))\n响应体: \(bodyStr)", fileName: fileName)
                throw MoonshotError.serverError(statusCode: httpResponse.statusCode)
            }
            
        } catch let urlError as URLError {
            DebugManager.shared.logFileProcessing("❌ 网络错误: \(urlError.localizedDescription)", fileName: fileName)
            DebugManager.shared.logFileProcessing("错误代码: \(urlError.code.rawValue)", fileName: fileName)
            DebugManager.shared.logAPIResponse(uploadURL, statusCode: 500, response: "网络错误: \(urlError.localizedDescription)")
            throw MoonshotError.serverError(statusCode: 500)
            
        } catch let decodingError as DecodingError {
            DebugManager.shared.logFileProcessing("❌ JSON解析错误: \(decodingError.localizedDescription)", fileName: fileName)
            DebugManager.shared.logAPIResponse(uploadURL, statusCode: 500, response: "JSON解析错误: \(decodingError.localizedDescription)")
            throw MoonshotError.decodingError
            
        } catch {
            DebugManager.shared.logFileProcessing("❌ 未知错误: \(error.localizedDescription)", fileName: fileName)
            DebugManager.shared.logAPIResponse(uploadURL, statusCode: 500, response: "错误: \(error.localizedDescription)")
            throw error
        }
    }
    
    // 通过Moonshot文件内容接口获取文本内容
    private func getFileContent(fileId: String) async throws -> String {
        let url = "\(baseURL)/v1/files/\(fileId)/content"
        var request = URLRequest(url: URL(string: url)!)
        request.httpMethod = "GET"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        
        let configuration = URLSessionConfiguration.default
        configuration.timeoutIntervalForRequest = 60.0
        let session = URLSession(configuration: configuration)
        
        let (data, response) = try await session.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw MoonshotError.serverError(statusCode: 0)
        }
        switch httpResponse.statusCode {
        case 200:
            return String(data: data, encoding: .utf8) ?? ""
        case 401:
            throw MoonshotError.unauthorized
        default:
            throw MoonshotError.serverError(statusCode: httpResponse.statusCode)
        }
    }

    // 从已上传的文件中提取原始内容（保留原有功能供其他场景使用）
    private func extractContentFromFile(fileId: String) async throws -> String {
        // 原有实现...
        let maxRetries = 3
        var retryCount = 0
        var lastError: Error?

        while retryCount < maxRetries {
            do {
                let model = "kimi-k2-turbo-preview"

                // 添加PromptConfig内容提取的提示词
                let extractContentSystemPrompt = "你是一个专业的内容提取助手。请从提供的文件中提取出关键信息，特别是任何可能用于生成文件名的信息。只返回提取的内容，不要添加解释或额外的说明。"
                
                // 构建聊天请求
                let messages: [ChatMessage] = [
                    ChatMessage(
                        role: "system", 
                        content: extractContentSystemPrompt
                    ),
                    ChatMessage(
                        role: "user", 
                        content: "请提取文件 \(fileId) 的内容，并关注可能用于生成文件名的关键信息。"
                    )
                ]
        
                // 配置请求
                let jsonEncoder = JSONEncoder()
                jsonEncoder.keyEncodingStrategy = .convertToSnakeCase
                let requestData = try jsonEncoder.encode(ChatRequest(
                    model: model,
                    messages: messages,
                    temperature: 0.1,
                    topP: 1.0
                ))
        
                var request = URLRequest(url: URL(string: "\(baseURL)/v1/chat/completions")!)
                request.httpMethod = "POST"
                request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
                request.setValue("application/json", forHTTPHeaderField: "Content-Type")
                request.httpBody = requestData
        
                // 执行请求
                let configuration = URLSessionConfiguration.default
                configuration.timeoutIntervalForRequest = 60.0
                let session = URLSession(configuration: configuration)
        
                let (data, response) = try await session.data(for: request)
        
                guard let httpResponse = response as? HTTPURLResponse else {
                    throw MoonshotError.serverError(statusCode: 0)
                }
        
                switch httpResponse.statusCode {
                case 200:
                    // 解码聊天响应
                    let chatResponse = try JSONDecoder().decode(ChatResponse.self, from: data)
                    
                    // 检查是否有选择项
                    guard let firstChoice = chatResponse.choices.first else {
                        throw MoonshotError.noContentExtracted
                    }
                    
                    // 返回提取的内容
                    return firstChoice.message.content
                
                case 401:
                    throw MoonshotError.unauthorized
                    
                case 429: // 速率限制
                    retryCount += 1
                    lastError = MoonshotError.serverError(statusCode: 429)
                    // 指数退避
                    let delay = Double(retryCount * retryCount) * 1.0
                    try await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
                    continue
                    
                default:
                    throw MoonshotError.serverError(statusCode: httpResponse.statusCode)
                }
            } catch let error as MoonshotError {
                // 检查是否是429错误
                if case let .serverError(statusCode) = error, statusCode == 429 {
                    retryCount += 1
                    lastError = error
                    // 指数退避
                    let delay = Double(retryCount * retryCount) * 1.0
                    try await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
                }
            } catch {
                throw error
            }
        }
        
        // 如果所有重试都失败了，抛出最后一个错误
        if let lastError = lastError {
            throw lastError
        }
        
        throw MoonshotError.noContentExtracted
    }
    
    // 从文件生成文件名（新增功能）
    func generateFileNameFromFile(fileURL: URL) async throws -> String {
        // 首先上传并提取文件内容
        let extractedContent = try await uploadFileAndExtractContent(fileURL: fileURL)
        let cleanedContent = sanitizeExtractedContent(extractedContent)
        
        // 然后使用提取的内容生成文件名
        return try await generateFileNameFromContent(content: cleanedContent)
    }
    
    // 根据提取的内容生成文件名（新增功能）
    private func generateFileNameFromContent(content: String) async throws -> String {
        let maxRetries = 3
        var retryCount = 0
        var lastError: Error?

        while retryCount < maxRetries {
            do {
                let model = "kimi-k2-turbo-preview"

                // 使用配置文件中的提示词
                let messages: [ChatMessage] = [
                    ChatMessage(
                        role: "system",
                        content: PromptConfig.shared.generateFileNameSystemPrompt
                    ),
                    ChatMessage(
                        role: "system",
                        content: content
                    ),
                    ChatMessage(
                        role: "user",
                        content: PromptConfig.shared.generateFileNameUserPrompt(content: "")
                    )
                ]
                
                let chatRequest = ChatRequest(
                    model: model,
                    messages: messages,
                    temperature: 0.6,
                    topP: 1.0
                )
                
                // 配置请求
                let jsonEncoder = JSONEncoder()
                jsonEncoder.keyEncodingStrategy = .convertToSnakeCase
                let requestData = try jsonEncoder.encode(chatRequest)
                
                let chatURL = "\(baseURL)/v1/chat/completions"
                var request = URLRequest(url: URL(string: chatURL)!)
                request.httpMethod = "POST"
                request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
                request.setValue("application/json", forHTTPHeaderField: "Content-Type")
                request.httpBody = requestData
                
                // 记录API请求
                let requestBodyString = String(data: requestData, encoding: .utf8) ?? "无法解析请求体"
                DebugManager.shared.logAPIRequest(
                    chatURL,
                    method: "POST",
                    headers: ["Authorization": "Bearer [HIDDEN]", "Content-Type": "application/json"],
                    body: requestBodyString
                )
                
                // 执行请求
                let configuration = URLSessionConfiguration.default
                configuration.timeoutIntervalForRequest = 60.0
                let session = URLSession(configuration: configuration)
                
                let (data, response) = try await session.data(for: request)
                
                guard let httpResponse = response as? HTTPURLResponse else {
                    throw MoonshotError.serverError(statusCode: 0)
                }
                
                // 记录API响应
                let responseString = String(data: data, encoding: .utf8) ?? "无法解析响应"
                DebugManager.shared.logAPIResponse(chatURL, statusCode: httpResponse.statusCode, response: responseString)
                
                switch httpResponse.statusCode {
                case 200:
                    // 解码聊天响应
                    let chatResponse = try JSONDecoder().decode(ChatResponse.self, from: data)
                    
                    // 检查是否有选择项
                    guard let firstChoice = chatResponse.choices.first else {
                        throw MoonshotError.noContentExtracted
                    }
                    
                    DebugManager.shared.logFileProcessing("成功生成文件名: \(firstChoice.message.content)", fileName: "")
                    // 返回提取的内容
                    return firstChoice.message.content
                
                case 401:
                    throw MoonshotError.unauthorized
                    
                case 429: // 速率限制
                    retryCount += 1
                    lastError = MoonshotError.serverError(statusCode: 429)
                    DebugManager.shared.logFileProcessing("遇到速率限制，第\(retryCount)次重试", fileName: "")
                    // 指数退避
                    let delay = Double(retryCount * retryCount) * 1.0
                    try await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
                    continue
                    
                default:
                    throw MoonshotError.serverError(statusCode: httpResponse.statusCode)
                }
            } catch let error as MoonshotError {
                // 检查是否是429错误
                if case let .serverError(statusCode) = error, statusCode == 429 {
                    retryCount += 1
                lastError = error
                DebugManager.shared.logFileProcessing("遇到速率限制，第\(retryCount)次重试", fileName: "")
                // 指数退避
                let delay = Double(retryCount * retryCount) * 1.0
                try await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
                }
            } catch {
                DebugManager.shared.logFileProcessing("生成文件名时出错: \(error.localizedDescription)", fileName: "")
                throw error
            }
        }
        
        // 如果所有重试都失败了，抛出最后一个错误
        if let lastError = lastError {
            throw lastError
        }
        
        throw MoonshotError.noContentExtracted
    }

    // 清洗模型返回的中间内容，去掉无关前缀段落
    private func sanitizeExtractedContent(_ text: String) -> String {
        var t = text
        // 去掉常见前缀
        let prefixes = ["文件内容如下：", "文件内容如下:", "关键信息提取：", "关键信息提取:", "内容：", "内容:"]
        for p in prefixes {
            if t.hasPrefix(p) {
                t = String(t.dropFirst(p.count))
            }
        }
        // 去掉多余空行
        t = t.replacingOccurrences(of: "\n\n+", with: "\n", options: .regularExpression)
        // 裁剪过长内容，避免提示词被稀释
        if t.count > 4000 { // 保护上限
            t = String(t.prefix(4000))
        }
        return t.trimmingCharacters(in: .whitespacesAndNewlines)
    }
    
    // 使用Python脚本生成文件名（新增功能）
    func generateFileNameFromPythonScript(fileURL: URL) async throws -> String {
        DebugManager.shared.logFileProcessing("🐍 开始调用Python脚本生成文件名", fileName: fileURL.lastPathComponent)
        
        do {
            // 调用Python脚本服务
            guard let result = try await PythonScriptService.shared.generateFileName(from: fileURL.path) else {
                DebugManager.shared.logFileProcessing("❌ Python脚本返回空结果", fileName: fileURL.lastPathComponent)
                throw MoonshotError.noContentExtracted
            }
            
            DebugManager.shared.logFileProcessing("✅ Python脚本生成文件名成功: \(result)", fileName: fileURL.lastPathComponent)
            return result
            
        } catch {
            DebugManager.shared.logFileProcessing("❌ Python脚本执行失败: \(error.localizedDescription)", fileName: fileURL.lastPathComponent)
            throw error
        }
    }
}
