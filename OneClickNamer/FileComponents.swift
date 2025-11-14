import SwiftUI
import Foundation

// MARK: - File List Item Component

struct FileListItemView: View {
    @Binding var item: FileItem
    @ObservedObject var fileManager: FileOperationManager
    
    @State private var isHovered = false
    @State private var showingEditField = false
    @State private var showToast = false
    @FocusState private var isEditingFocused: Bool
    
    var body: some View {
        VStack(alignment: .leading, spacing: MacOSDesignSystem.Spacing.xsmall) {
            // Main file info row
            HStack(spacing: MacOSDesignSystem.Spacing.small) {
                // File icon
                FileIconView(url: item.url)
                
                // File name and status
                VStack(alignment: .leading, spacing: MacOSDesignSystem.Spacing.xxsmall) {
                    Text(item.url.lastPathComponent)
                        .font(MacOSDesignSystem.Typography.body)
                        .foregroundColor(MacOSDesignSystem.Colors.textPrimary)
                        .lineLimit(1)
                    
                    FileStatusView(item: item, onWaitingTap: {
                        // 显示诊断Toast
                        showToast = true
                        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) { showToast = false }
                        // 打印诊断信息
                        let name = item.url.lastPathComponent
                        let nf = item.newFileName.trimmingCharacters(in: .whitespacesAndNewlines)
                        DebugManager.shared.logFileProcessing("📡 Waiting状态被点击，开始诊断", fileName: name)
                        DebugManager.shared.logFileProcessing("isProcessingFiles=\(fileManager.isProcessingFiles)", fileName: name)
                        DebugManager.shared.logFileProcessing("activeTaskCount=\(fileManager.activeTaskCountExposed) pendingTaskCount=\(fileManager.pendingTaskCountExposed)", fileName: name)
                        DebugManager.shared.logFileProcessing("item.isProcessing=\(item.isProcessing) item.isValid=\(item.isValid)", fileName: name)
                        DebugManager.shared.logFileProcessing("item.newFileName='\(nf)' (len=\(nf.count))", fileName: name)
                        DebugManager.shared.logFileProcessing("usePythonScript=\(SettingsManager.shared.usePythonScript)", fileName: name)
                    })
                }
                
                Spacer()
                
                // Action buttons
                HStack(spacing: MacOSDesignSystem.Spacing.xsmall) {
                    if item.isProcessing {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle())
                            .scaleEffect(0.8)
                    } else {
                        // Copy button
                        Button(action: { copyToClipboard(item.newFileName) }) {
                            Image(systemName: "doc.on.doc")
                                .font(.system(size: 12))
                        }
                        .buttonStyle(PlainButtonStyle())
                        .foregroundColor(MacOSDesignSystem.Colors.textSecondary)
                        .help("Copy new filename")
                        .opacity(item.isValid ? 1 : 0.5)
                        .disabled(!item.isValid)
                        
                        // Edit button
                        Button(action: { showingEditField.toggle() }) {
                            Image(systemName: showingEditField ? "checkmark" : "pencil")
                                .font(.system(size: 12))
                        }
                        .buttonStyle(PlainButtonStyle())
                        .foregroundColor(MacOSDesignSystem.Colors.primary)
                        .help(showingEditField ? "Save changes" : "Edit filename")
                        
                        // Remove button
                        Button(action: { fileManager.removeFileItem(id: item.id) }) {
                            Image(systemName: "xmark")
                                .font(.system(size: 12))
                        }
                        .buttonStyle(PlainButtonStyle())
                        .foregroundColor(MacOSDesignSystem.Colors.error)
                        .help("Remove file")
                    }
                }
            }
            
            // Editable filename field（移除内置勾/叉按钮，使用上方的保存/取消）
            if showingEditField {
                EditableFilenameField(
                    filename: item.newFileName,
                    onSave: { newName in
                        let ok = fileManager.updateFileName(fileItem: item, newName: newName)
                        if ok { showingEditField = false }
                    },
                    onCancel: {
                        showingEditField = false
                    },
                    onLiveChange: { newValue in
                        _ = fileManager.updateFileName(fileItem: item, newName: newValue)
                    }
                )
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
            
            // Error message if any
            if let errorMessage = item.errorMessage {
                HStack {
                    Image(systemName: "exclamationmark.triangle")
                        .foregroundColor(MacOSDesignSystem.Colors.error)
                        .font(.system(size: 10))
                    
                    Text(errorMessage)
                        .font(MacOSDesignSystem.Typography.caption)
                        .foregroundColor(MacOSDesignSystem.Colors.error)
                    
                    Spacer()
                }
                .padding(MacOSDesignSystem.Spacing.xsmall)
                .background(MacOSDesignSystem.Colors.error.opacity(0.1))
                .cornerRadius(MacOSDesignSystem.CornerRadius.small)
            }
        }
        .padding(MacOSDesignSystem.Spacing.medium)
        .background(
            RoundedRectangle(cornerRadius: MacOSDesignSystem.CornerRadius.medium)
                .fill(isHovered ? MacOSDesignSystem.Colors.hoverBackground : Color.clear)
        )
        .overlay(
            Group {
                if showToast {
                    HStack(spacing: MacOSDesignSystem.Spacing.xsmall) {
                        Image(systemName: "info.circle")
                            .foregroundColor(MacOSDesignSystem.Colors.primary)
                            .font(.system(size: 12))
                        Text("正在诊断 Waiting 状态…请查看调试窗口日志")
                            .font(MacOSDesignSystem.Typography.caption)
                            .foregroundColor(MacOSDesignSystem.Colors.textPrimary)
                    }
                    .padding(MacOSDesignSystem.Spacing.small)
                    .background(MacOSDesignSystem.Colors.backgroundElevated)
                    .cornerRadius(MacOSDesignSystem.CornerRadius.small)
                    .overlay(
                        RoundedRectangle(cornerRadius: MacOSDesignSystem.CornerRadius.small)
                            .stroke(MacOSDesignSystem.Colors.border, lineWidth: 0.5)
                    )
                    .transition(.opacity)
                }
            }, alignment: .topTrailing
        )
        .onHover { hovering in
            withAnimation(MacOSDesignSystem.Animations.quick) {
                isHovered = hovering
            }
        }
    }
    
    private func copyToClipboard(_ text: String) {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(text, forType: .string)
    }
}

// MARK: - File Icon Component

struct FileIconView: View {
    let url: URL
    
    var body: some View {
        Group {
            let icon = NSWorkspace.shared.icon(forFile: url.path)
            Image(nsImage: icon)
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(width: 24, height: 24)
        }
    }
}

// MARK: - File Status Component

struct FileStatusView: View {
    let item: FileItem
    let onWaitingTap: (() -> Void)?
    
    var body: some View {
        HStack(spacing: MacOSDesignSystem.Spacing.xxsmall) {
            if item.isProcessing {
                ProgressView()
                    .progressViewStyle(CircularProgressViewStyle(tint: MacOSDesignSystem.Colors.primary))
                    .scaleEffect(0.6)
                
                Text("Processing...")
                    .font(MacOSDesignSystem.Typography.caption)
                    .foregroundColor(MacOSDesignSystem.Colors.textSecondary)
            } else if item.isValid || !item.newFileName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                Image(systemName: item.isValid ? "checkmark.circle.fill" : "exclamationmark.circle")
                    .font(.system(size: 10))
                    .foregroundColor(item.isValid ? MacOSDesignSystem.Colors.success : MacOSDesignSystem.Colors.warning)
                
                Text(item.newFileName)
                    .font(MacOSDesignSystem.Typography.caption)
                    .foregroundColor(MacOSDesignSystem.Colors.textSecondary)
                    .lineLimit(1)
            } else {
                Image(systemName: "questionmark.circle")
                    .font(.system(size: 10))
                    .foregroundColor(MacOSDesignSystem.Colors.warning)
                
                Text("Waiting for processing")
                    .font(MacOSDesignSystem.Typography.caption)
                    .foregroundColor(MacOSDesignSystem.Colors.textSecondary)
                    .contentShape(Rectangle())
                    .onTapGesture { onWaitingTap?() }
            }
        }
    }
}

// MARK: - Editable Filename Field

struct EditableFilenameField: View {
    let filename: String
    let onSave: (String) -> Void
    let onCancel: () -> Void
    let onLiveChange: (String) -> Void
    
    @State private var editedFilename: String = ""
    @FocusState private var isFocused: Bool
    
    var body: some View {
        HStack(spacing: MacOSDesignSystem.Spacing.small) {
            TextField("输入新文件名", text: $editedFilename, onCommit: {
                saveChanges()
            })
            .textFieldStyle(PlainTextFieldStyle())
            .font(MacOSDesignSystem.Typography.mono)
            .padding(MacOSDesignSystem.Spacing.small)
            .background(MacOSDesignSystem.Colors.inputBackground) // Lighter background
            .cornerRadius(MacOSDesignSystem.CornerRadius.small)
            .overlay(
                RoundedRectangle(cornerRadius: MacOSDesignSystem.CornerRadius.small)
                    .stroke(MacOSDesignSystem.Colors.border, lineWidth: 0.5) // Lighter border
            )
            .focused($isFocused)
            .onAppear {
                editedFilename = filename
                isFocused = true
            }
            .onChange(of: editedFilename) { _, newValue in
                onLiveChange(newValue)
            }
        }
    }
    
    private func saveChanges() {
        let trimmed = editedFilename.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty {
            onSave(trimmed)
        }
    }
}
