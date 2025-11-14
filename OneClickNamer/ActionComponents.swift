import SwiftUI
import Foundation

/// 自定义macOS风格进度视图
struct CustomProgressView: View {
    @State private var isAnimating = false
    
    var body: some View {
        ZStack {
            // 背景圆环
            Circle()
                .stroke(Color(NSColor.separatorColor).opacity(0.3), lineWidth: 2)
                .frame(width: 20, height: 20)
            
            // 进度圆弧
            Circle()
                .trim(from: 0, to: 0.3)
                .stroke(MacOSDesignSystem.Colors.primary, lineWidth: 2)
                .frame(width: 20, height: 20)
                .rotationEffect(.degrees(isAnimating ? 360 : 0))
                .animation(
                    Animation.linear(duration: 1)
                        .repeatForever(autoreverses: false),
                    value: isAnimating
                )
        }
        .onAppear {
            isAnimating = true
        }
        .onDisappear {
            isAnimating = false
        }
    }
}

// MARK: - Action Button Components

struct ActionButtonBar: View {
    let fileCount: Int
    let canProcess: Bool
    let isProcessing: Bool
    let onProcess: () -> Void
    let onAddFiles: () -> Void
    
    var body: some View {
        HStack(spacing: MacOSDesignSystem.Spacing.medium) {
            // Add files button
            Button(action: onAddFiles) {
                HStack(spacing: MacOSDesignSystem.Spacing.xsmall) {
                    Image(systemName: "plus.circle.fill")
                        .font(.system(size: 14))
                    Text("Add Files")
                        .font(MacOSDesignSystem.Typography.body)
                }
                .padding(.horizontal, MacOSDesignSystem.Spacing.large)
                .padding(.vertical, MacOSDesignSystem.Spacing.medium)
            }
            .buttonStyle(PlainButtonStyle())
            .background(
                RoundedRectangle(cornerRadius: MacOSDesignSystem.CornerRadius.medium)
                    .fill(MacOSDesignSystem.Colors.backgroundElevated)
                    .overlay(
                        RoundedRectangle(cornerRadius: MacOSDesignSystem.CornerRadius.medium)
                            .stroke(MacOSDesignSystem.Colors.border, lineWidth: 1)
                    )
            )
            .foregroundColor(MacOSDesignSystem.Colors.textPrimary)
            .disabled(isProcessing)
            
            Spacer()
            
            // Process button
            Button(action: onProcess) {
                HStack(spacing: MacOSDesignSystem.Spacing.xsmall) {
                    if isProcessing {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                            .scaleEffect(0.8)
                    } else {
                        Image(systemName: "wand.and.stars")
                            .font(.system(size: 14))
                    }
                    
                    Text(isProcessing ? "Processing..." : "Rename Files")
                        .font(MacOSDesignSystem.Typography.body)
                        .fontWeight(.medium)
                }
                .padding(.horizontal, MacOSDesignSystem.Spacing.xlarge)
                .padding(.vertical, MacOSDesignSystem.Spacing.medium)
            }
            .buttonStyle(PlainButtonStyle())
            .background(
                RoundedRectangle(cornerRadius: MacOSDesignSystem.CornerRadius.medium)
                    .fill(canProcess ? MacOSDesignSystem.Colors.primary : Color.gray.opacity(0.5))
            )
            .foregroundColor(.white)
            .disabled(!canProcess || isProcessing)
            .help(fileCount == 0 ? "Add files to rename" : "Start renaming files")
        }
        .padding(MacOSDesignSystem.Spacing.large)
        .background(MacOSDesignSystem.Colors.backgroundElevated)
        .cornerRadius(MacOSDesignSystem.CornerRadius.large)
        .overlay(
            RoundedRectangle(cornerRadius: MacOSDesignSystem.CornerRadius.large)
                .stroke(MacOSDesignSystem.Colors.border, lineWidth: 1)
        )
    }
    
    private func backgroundColor(for status: ProcessingStatus) -> Color {
        switch status {
        case .error:
            return MacOSDesignSystem.Colors.error.opacity(0.1)
        default:
            return MacOSDesignSystem.Colors.backgroundSecondary
        }
    }
    
    private func borderColor(for status: ProcessingStatus) -> Color {
        switch status {
        case .error:
            return MacOSDesignSystem.Colors.error.opacity(0.3)
        default:
            return MacOSDesignSystem.Colors.border
        }
    }
}

// MARK: - Status Components

struct ProcessingStatusView: View {
    let status: ProcessingStatus
    let progress: Double
    let message: String
    
    var body: some View {
        HStack(spacing: MacOSDesignSystem.Spacing.small) {
            switch status {
            case .idle:
                EmptyView()
                
            case .processing:
                // Subtle loading indicator
                CustomProgressSpinner()
                    .frame(width: 14, height: 14)
                
                VStack(alignment: .leading, spacing: MacOSDesignSystem.Spacing.xxsmall) {
                    Text("Processing...")
                        .font(MacOSDesignSystem.Typography.caption)
                        .foregroundColor(MacOSDesignSystem.Colors.textSecondary)
                    
                    if !message.isEmpty {
                        Text(message)
                            .font(MacOSDesignSystem.Typography.caption)
                            .foregroundColor(MacOSDesignSystem.Colors.textTertiary)
                    }
                }
                
            case .completed:
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 12))
                    .foregroundColor(MacOSDesignSystem.Colors.success)
                
                Text("Completed")
                    .font(MacOSDesignSystem.Typography.caption)
                    .foregroundColor(MacOSDesignSystem.Colors.success)
                
            case .error(let error):
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 12))
                    .foregroundColor(MacOSDesignSystem.Colors.error)
                
                VStack(alignment: .leading, spacing: MacOSDesignSystem.Spacing.xxsmall) {
                    Text("Failed")
                        .font(MacOSDesignSystem.Typography.caption)
                        .foregroundColor(MacOSDesignSystem.Colors.error)
                    
                    Text(error)
                        .font(MacOSDesignSystem.Typography.caption)
                        .foregroundColor(MacOSDesignSystem.Colors.textTertiary)
                }
            }
        }
        .padding(.horizontal, MacOSDesignSystem.Spacing.medium)
        .padding(.vertical, MacOSDesignSystem.Spacing.small)
        .background(
            RoundedRectangle(cornerRadius: MacOSDesignSystem.CornerRadius.small)
                .fill(backgroundColor(for: status))
                .opacity(0.8)
        )
        .overlay(
            RoundedRectangle(cornerRadius: MacOSDesignSystem.CornerRadius.small)
                .stroke(borderColor(for: status).opacity(0.3), lineWidth: 0.5)
        )
    }
    
    private func backgroundColor(for status: ProcessingStatus) -> Color {
        switch status {
        case .error:
            return MacOSDesignSystem.Colors.error.opacity(0.1)
        default:
            return MacOSDesignSystem.Colors.backgroundSecondary
        }
    }
    
    private func borderColor(for status: ProcessingStatus) -> Color {
        switch status {
        case .error:
            return MacOSDesignSystem.Colors.error.opacity(0.3)
        default:
            return MacOSDesignSystem.Colors.border
        }
    }
}

enum ProcessingStatus: Equatable {
    case idle
    case processing
    case completed
    case error(String)
}

// MARK: - Settings Components

struct ModernSettingsView: View {
    @ObservedObject var settingsManager: SettingsManager
    @Binding var isVisible: Bool
    
    @State private var apiKey: String = ""
    @State private var showAPIKey: Bool = false
    
    var body: some View {
        VStack(spacing: 0) {
            // Content - 移除Header，直接显示内容
            VStack(spacing: MacOSDesignSystem.Spacing.xlarge) {
                // API Key Section
                APIKeySettingsView(
                    apiKey: $apiKey,
                    showAPIKey: $showAPIKey,
                    onSave: saveSettings
                )
                
                // Divider
                Divider()
                    .padding(.horizontal, -MacOSDesignSystem.Spacing.large)
            }
            .padding(MacOSDesignSystem.Spacing.xlarge)
            
            Spacer()
            
            // Footer - 增加底部空间
            SettingsFooterView(onSave: saveSettings, onCancel: { isVisible = false })
                .padding(.bottom, MacOSDesignSystem.Spacing.xlarge) // 增加底部空间
        }
        .frame(width: 500, height: 240) // 减少高度，移除Header区域
        .background(MacOSDesignSystem.Colors.backgroundElevated)
        .cornerRadius(MacOSDesignSystem.CornerRadius.xlarge)
        .overlay(
            RoundedRectangle(cornerRadius: MacOSDesignSystem.CornerRadius.xlarge)
                .stroke(MacOSDesignSystem.Colors.border, lineWidth: 1)
        )
        .shadow(
            color: MacOSDesignSystem.Shadows.large().color,
            radius: MacOSDesignSystem.Shadows.large().radius,
            x: MacOSDesignSystem.Shadows.large().x,
            y: MacOSDesignSystem.Shadows.large().y
        )
        .onAppear {
            apiKey = settingsManager.apiKey
        }
    }
    
    private func saveSettings() {
        settingsManager.apiKey = apiKey
        settingsManager.saveSettings()
        isVisible = false
    }
}

struct SettingsHeaderView: View {
    let onClose: () -> Void
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: MacOSDesignSystem.Spacing.xxsmall) {
                Text("Settings")
                    .font(MacOSDesignSystem.Typography.title2)
                    .foregroundColor(MacOSDesignSystem.Colors.textPrimary)
                
                Text("Configure your preferences")
                    .font(MacOSDesignSystem.Typography.caption)
                    .foregroundColor(MacOSDesignSystem.Colors.textSecondary)
            }
            
            Spacer()
            
            Button(action: onClose) {
                Image(systemName: "xmark")
                    .font(.system(size: 12))
                    .foregroundColor(MacOSDesignSystem.Colors.textSecondary)
                    .padding(MacOSDesignSystem.Spacing.xsmall)
            }
            .buttonStyle(PlainButtonStyle())
            .background(
                Circle()
                    .fill(MacOSDesignSystem.Colors.backgroundSecondary)
            )
            .help("Close settings")
        }
        .padding(MacOSDesignSystem.Spacing.xlarge)
    }
}

struct APIKeySettingsView: View {
    @Binding var apiKey: String
    @Binding var showAPIKey: Bool
    let onSave: () -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: MacOSDesignSystem.Spacing.medium) {
            Text("API Configuration")
                .font(MacOSDesignSystem.Typography.title3)
                .foregroundColor(MacOSDesignSystem.Colors.textPrimary)
            
            HStack(spacing: MacOSDesignSystem.Spacing.small) {
                if showAPIKey {
                    TextField("输入API密钥", text: $apiKey)
                        .textFieldStyle(PlainTextFieldStyle())
                        .font(MacOSDesignSystem.Typography.mono)
                } else {
                    SecureField("输入API密钥", text: $apiKey)
                        .textFieldStyle(PlainTextFieldStyle())
                        .font(MacOSDesignSystem.Typography.mono)
                }
                
                Button(action: { showAPIKey.toggle() }) {
                    Image(systemName: showAPIKey ? "eye.slash" : "eye")
                        .font(.system(size: 14))
                }
                .buttonStyle(PlainButtonStyle())
                .foregroundColor(MacOSDesignSystem.Colors.textSecondary)
            }
            .padding(MacOSDesignSystem.Spacing.medium)
            .background(MacOSDesignSystem.Colors.backgroundSecondary) // Even lighter background
            .cornerRadius(MacOSDesignSystem.CornerRadius.medium)
            .overlay(
                RoundedRectangle(cornerRadius: MacOSDesignSystem.CornerRadius.medium)
                    .stroke(MacOSDesignSystem.Colors.border.opacity(0.3), lineWidth: 1) // Softer border
            )
            
            Text("您的API密钥将安全存储在系统中")
                .font(MacOSDesignSystem.Typography.caption)
                .foregroundColor(MacOSDesignSystem.Colors.textTertiary) // Lighter text
        }
    }
}

struct SettingsInfoView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: MacOSDesignSystem.Spacing.small) {
            Text("关于")
                .font(MacOSDesignSystem.Typography.title3)
                .foregroundColor(MacOSDesignSystem.Colors.textPrimary)
            
            HStack(spacing: MacOSDesignSystem.Spacing.medium) {
                Image(systemName: "info.circle")
                    .font(.system(size: 16))
                    .foregroundColor(MacOSDesignSystem.Colors.primary)
                
                VStack(alignment: .leading, spacing: MacOSDesignSystem.Spacing.xxsmall) {
                    Text("一键正名使用AI智能分析文件内容并自动重命名。")
                        .font(MacOSDesignSystem.Typography.bodySmall)
                        .foregroundColor(MacOSDesignSystem.Colors.textPrimary)
                    
                    Text("文件安全本地处理，保护您的隐私。")
                        .font(MacOSDesignSystem.Typography.caption)
                        .foregroundColor(MacOSDesignSystem.Colors.textSecondary)
                }
            }
            .padding(MacOSDesignSystem.Spacing.medium)
            .background(MacOSDesignSystem.Colors.inputBackground) // Lighter background
            .cornerRadius(MacOSDesignSystem.CornerRadius.medium)
            .overlay(
                RoundedRectangle(cornerRadius: MacOSDesignSystem.CornerRadius.medium)
                    .stroke(MacOSDesignSystem.Colors.border, lineWidth: 0.5)
            )
        }
    }
}

struct SettingsFooterView: View {
    let onSave: () -> Void
    let onCancel: () -> Void
    
    var body: some View {
        HStack {
            Button(action: onCancel) {
                Text("取消")
                    .font(MacOSDesignSystem.Typography.body)
                    .padding(.horizontal, MacOSDesignSystem.Spacing.xlarge)
                    .padding(.vertical, MacOSDesignSystem.Spacing.medium)
            }
            .buttonStyle(PlainButtonStyle())
            .foregroundColor(MacOSDesignSystem.Colors.textPrimary) // Normal text color, not grayed out
            
            Spacer()
            
            Button(action: onSave) {
                Text("保存设置")
                    .font(MacOSDesignSystem.Typography.body)
                    .fontWeight(.medium)
                    .padding(.horizontal, MacOSDesignSystem.Spacing.xlarge)
                    .padding(.vertical, MacOSDesignSystem.Spacing.medium)
            }
            .buttonStyle(PlainButtonStyle())
            .background(MacOSDesignSystem.Colors.primary)
            .foregroundColor(.white)
            .cornerRadius(MacOSDesignSystem.CornerRadius.medium)
        }
        .padding(MacOSDesignSystem.Spacing.xlarge)
        .background(MacOSDesignSystem.Colors.backgroundSecondary)
    }
}