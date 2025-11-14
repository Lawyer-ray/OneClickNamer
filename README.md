# OneClickNamer（一键正名）

一款面向法律文书的智能文件命名工具。通过接入 Moonshot/Kimi 大模型，从文书内容中自动提取核心类型与当事人信息，生成规范化文件名：`文件核心类型（XXX与XXX案件）_YYYYMMDD收`。

## 特性
- 法律文书命名规则内置，严格输出格式
- 维护提示词于 Markdown，系统日期自动注入
- 拖拽批量处理，实时状态展示与调试窗口
- 可手动校正文件名并一键重命名
- 支持 Swift 直连 Moonshot API（已默认启用）

## 快速开始
- 环境：macOS 13+、Xcode 15+、Swift 5.9+
- 克隆并打开 `OneClickNamer.xcodeproj`，直接运行
- 在应用设置中填入 `API Key`（仓库不含密钥，默认留空）

## 使用说明
1. 打开应用，点击右上角齿轮图标进入设置，填入 `Moonshot API Key`
2. 将 PDF/Word/图片等法律文书拖入窗口
3. 等待生成，必要时可在行内编辑文件名
4. 点击右下角 `Rename Files` 批量重命名

## 命名规则（摘要）
- 核心结构：`文件核心类型（XXX与XXX案件）_YYYYMMDD收`
- 核心类型仅可为：`交纳诉讼费用通知书`、`民事判决书`、`民事裁定书`、`民事调解书`；无明确标题时为`无明确核心类型`
- 当事人格式：`甲与乙案件`；多方示例：`甲与乙、丙、丁公司案件`
- 日期：使用接收当天系统日期 `YYYYMMDD`
- 禁止：直接复用原文件名、删减结构要素、更改顺序

完整规则见 `OneClickNamer/Prompts/UserPrompt.md` 与 `PromptConfig.swift`。

## 架构概览
- `APIServices.swift`：Moonshot API 封装（上传文件→获取内容→生成文件名）
- `PromptConfig.swift`：系统/用户提示词加载与日期注入
- `FileOperationManager.swift`：队列与状态管理、重命名逻辑
- `UIComponents.swift`/`FileComponents.swift`：现代化界面与文件项组件
- `DebugManager.swift`：调试窗口与请求/响应日志

## 配置
- 模型：`kimi-k2-turbo-preview`（可在 `APIServices.swift` 调整）
- 温度：`0.6`（对齐 Python 示例）
- 直连消息结构：
  - system：系统提示词
  - system：文件内容文本（OCR/解析）
  - user：命名规则（不含文件内容）

## 安全与隐私
- 本仓库不包含任何密钥，`SettingsManager.swift` 默认 `apiKey` 为空
- 请勿将真实文书内容或密钥提交到公共仓库/issue
- 发送至模型的内容仅用于生成文件名，请自行评估合规要求

## 贡献
- Issue/PR 欢迎！建议在 PR 中附：问题描述、修改点、测试截图/日志
- 约定：不提交任何密钥与隐私数据；遵循现有代码风格与架构

## 许可证
本项目采用 MIT License，详见 `LICENSE`。