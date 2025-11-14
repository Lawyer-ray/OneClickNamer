//
//  DoubaoService.swift
//  OneClickNamer
//
//  Created by HuangSong21 on 2025/10/9.
//

// 豆包API服务类 - 已废弃，使用Moonshot API替代
/*
import Foundation
import Combine

/// 豆包API服务类
class DoubaoService: ObservableObject {
    // API配置
    private let baseURL = "https://ark.cn-beijing.volces.com/api/v3/chat/completions"
    private let session: URLSession
    
    /// 初始化服务
    init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 120
        config.timeoutIntervalForResource = 180
        config.waitsForConnectivity = true
        config.shouldUseExtendedBackgroundIdleMode = true
        session = URLSession(configuration: config)
    }
    
    // 数据结构定义
    struct ContentText: Codable {
        let type: String
        let text: String
    }
    
    struct Message: Codable {
        let role: String
        let content: [ContentText]
    }
    
    struct ChatRequest: Codable {
        let model: String
        let max_completion_tokens: Int
        let messages: [Message]
        let reasoning_effort: String
    }
    
    struct ChatResponse: Codable {
        struct Choice: Codable {
            struct Message: Codable {
                struct ContentItem: Codable {
                    let type: String
                    let text: String?
                }
                let content: [ContentItem]
            }
            let message: Message
        }
        let choices: [Choice]
    }
    
    /// 生成文件名
    func generateFileName(for fileURL: URL, apiKey: String) async throws -> String {
        // 读取文件内容
        let fileContent = try String(contentsOf: fileURL, encoding: .utf8)
        
        // 构建请求消息
        let systemMessage = Message(role: "system", content: [
            ContentText(type: "text", text: PromptConfig.shared.generateFileNameSystemPrompt)
        ])
        
        let userMessage = Message(role: "user", content: [
            ContentText(type: "text", text: PromptConfig.shared.generateFileNameUserPrompt(content: fileContent))
        ])
        
        let chatRequest = ChatRequest(
            model: "doubao-pro-32k",
            max_completion_tokens: 100,
            messages: [systemMessage, userMessage],
            reasoning_effort: "low"
        )
        
        // 发送请求
        var request = URLRequest(url: URL(string: baseURL)!)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let encoder = JSONEncoder()
        request.httpBody = try encoder.encode(chatRequest)
        
        let (data, response) = try await session.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw NSError(domain: "InvalidResponse", code: 0)
        }
        
        if httpResponse.statusCode == 200 {
            let decoder = JSONDecoder()
            let chatResponse = try decoder.decode(ChatResponse.self, from: data)
            
            if let firstChoice = chatResponse.choices.first {
                let contentText = firstChoice.message.content.compactMap { $0.text }.joined()
                return contentText.trimmingCharacters(in: .whitespacesAndNewlines)
            }
        }
        
        throw NSError(domain: "APIError", code: httpResponse.statusCode)
    }
}
*/