import SwiftUI
import Foundation
import UniformTypeIdentifiers

// MARK: - Header Components

struct ModernErrorBanner: View {
    var message: String
    let onDismiss: () -> Void
    
    var body: some View {
        HStack(spacing: MacOSDesignSystem.Spacing.small) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundColor(MacOSDesignSystem.Colors.error)
                .font(.system(size: 16))
            
            Text(message)
                .font(MacOSDesignSystem.Typography.body)
                .foregroundColor(MacOSDesignSystem.Colors.textPrimary)
                .lineLimit(2)
            
            Spacer()
            
            Button(action: onDismiss) {
                Image(systemName: "xmark")
                    .font(.system(size: 12))
                    .foregroundColor(MacOSDesignSystem.Colors.textSecondary)
            }
            .buttonStyle(PlainButtonStyle())
        }
        .padding(MacOSDesignSystem.Spacing.medium)
        .background(MacOSDesignSystem.Colors.error.opacity(0.1))
        .cornerRadius(MacOSDesignSystem.CornerRadius.medium)
        .overlay(
            RoundedRectangle(cornerRadius: MacOSDesignSystem.CornerRadius.medium)
                .stroke(MacOSDesignSystem.Colors.error.opacity(0.3), lineWidth: 1)
        )
        .padding(.horizontal, MacOSDesignSystem.Spacing.large)
    }
}

// MARK: - Custom Progress Spinner

struct CustomProgressSpinner: View {
    @State private var isAnimating = false
    
    var body: some View {
        ZStack {
            Circle()
                .stroke(MacOSDesignSystem.Colors.textSecondary.opacity(0.2), lineWidth: 2)
                .frame(width: 16, height: 16)
            
            Circle()
                .trim(from: 0, to: 0.3)
                .stroke(MacOSDesignSystem.Colors.primary, lineWidth: 2)
                .frame(width: 16, height: 16)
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

struct AppHeaderView: View {
    @Binding var showSettings: Bool
    @StateObject private var debugManager = DebugManager.shared
    @GestureState private var isDetectingLongPress = false
    @State private var longPressTimer: Timer?
    
    var body: some View {
        HStack {
            // App icon and title with long press gesture
            HStack(spacing: MacOSDesignSystem.Spacing.small) {
                Image(systemName: "doc.text.magnifyingglass")
                    .font(.system(size: 24))
                    .foregroundColor(MacOSDesignSystem.Colors.primary)
                
                VStack(alignment: .leading, spacing: MacOSDesignSystem.Spacing.xxsmall) {
                    Text("一键正名")
                        .font(MacOSDesignSystem.Typography.title2)
                        .foregroundColor(MacOSDesignSystem.Colors.textPrimary)
                        .onTapGesture {
                            // 单击无操作
                        }
                        .gesture(
                            LongPressGesture(minimumDuration: 1.0)
                                .updating($isDetectingLongPress) { currentState, gestureState, transaction in
                                    gestureState = currentState
                                }
                                .onEnded { _ in
                                    debugManager.isDebugWindowVisible = true
                                }
                        )
                        .help("长按1秒显示调试窗口")
                    
                    Text("识内容，正其名")
                        .font(MacOSDesignSystem.Typography.caption)
                        .foregroundColor(MacOSDesignSystem.Colors.textSecondary)
                }
            }
            
            Spacer()
            
            // Settings button
            Button(action: { showSettings.toggle() }) {
                Image(systemName: "gear")
                    .font(.system(size: 16))
                    .foregroundColor(MacOSDesignSystem.Colors.textSecondary)
                    .padding(MacOSDesignSystem.Spacing.small)
                    .background(
                        Circle()
                            .fill(MacOSDesignSystem.Colors.backgroundElevated)
                            .overlay(
                                Circle()
                                    .stroke(MacOSDesignSystem.Colors.border, lineWidth: 0.5)
                            )
                    )
            }
            .buttonStyle(PlainButtonStyle())
            .help("Settings (⌘,)")
        }
        .padding(MacOSDesignSystem.Spacing.large)
    }
}

// MARK: - Drop Zone Components

struct ModernDropZoneView: View {
    @ObservedObject var fileManager: FileOperationManager
    let onFilesDropped: ([URL]) -> Void
    let onEmptyStateTap: () -> Void
    
    @State private var isDragOver = false
    @State private var dragAnimation = false
    
    var body: some View {
        Group {
            if fileManager.droppedFileItems.isEmpty {
                EmptyDropZoneView(isDragOver: $isDragOver, onTap: onEmptyStateTap)
            } else {
                FileListDropZoneView(fileManager: fileManager, isDragOver: $isDragOver)
            }
        }
        .onDrop(of: [UTType.fileURL], isTargeted: $isDragOver) { providers in
            handleDrop(providers: providers)
        }
        .animation(MacOSDesignSystem.Animations.standard, value: isDragOver)
        .animation(MacOSDesignSystem.Animations.standard, value: fileManager.droppedFileItems.count)
    }
    
    private func handleDrop(providers: [NSItemProvider]) -> Bool {
        Task { @MainActor in
            var urls: [URL] = []
            
            for provider in providers {
                do {
                    if let data = try await provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) as? Data,
                       let url = URL(dataRepresentation: data, relativeTo: nil) {
                        urls.append(url)
                    }
                } catch {
                    // 忽略单个文件加载错误
                    continue
                }
            }
            
            if !urls.isEmpty {
                onFilesDropped(urls)
            }
        }
        
        return true
    }
}

struct EmptyDropZoneView: View {
    @Binding var isDragOver: Bool
    let onTap: () -> Void
    
    var body: some View {
        VStack(spacing: MacOSDesignSystem.Spacing.xlarge) {
            // Animated icon
            ZStack {
                Circle()
                    .fill(MacOSDesignSystem.Colors.dropZoneBackground)
                    .frame(width: 120, height: 120)
                    .overlay(
                        Circle()
                            .strokeBorder(
                                LinearGradient(
                                    colors: isDragOver ? 
                                        [MacOSDesignSystem.Colors.dropZoneBorder, MacOSDesignSystem.Colors.dropZoneBorderActive] :
                                        [MacOSDesignSystem.Colors.border, MacOSDesignSystem.Colors.border],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: isDragOver ? 3 : 2
                            )
                    )
                
                Image(systemName: isDragOver ? "arrow.down.doc.fill" : "doc.fill")
                    .font(.system(size: 48))
                    .foregroundColor(
                        isDragOver ? MacOSDesignSystem.Colors.primary : MacOSDesignSystem.Colors.textSecondary
                    )
                    .scaleEffect(isDragOver ? 1.1 : 1.0)
                    .animation(MacOSDesignSystem.Animations.standard, value: isDragOver)
            }
            
            VStack(spacing: MacOSDesignSystem.Spacing.small) {
                Text("Drop files here")
                    .font(MacOSDesignSystem.Typography.title3)
                    .foregroundColor(MacOSDesignSystem.Colors.textPrimary)
                
                Text("or click to browse")
                    .font(MacOSDesignSystem.Typography.body)
                    .foregroundColor(MacOSDesignSystem.Colors.textSecondary)
            }
            
            // Browse button
            Button(action: onTap) {
                HStack(spacing: MacOSDesignSystem.Spacing.xsmall) {
                    Image(systemName: "folder")
                    Text("Browse Files")
                }
                .font(MacOSDesignSystem.Typography.body)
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
            .foregroundColor(MacOSDesignSystem.Colors.primary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(
            RoundedRectangle(cornerRadius: MacOSDesignSystem.CornerRadius.xlarge)
                .fill(MacOSDesignSystem.Colors.inputBackground) // Much lighter background
                .overlay(
                    RoundedRectangle(cornerRadius: MacOSDesignSystem.CornerRadius.xlarge)
                        .stroke(
                            isDragOver ? MacOSDesignSystem.Colors.dropZoneBorder : MacOSDesignSystem.Colors.border.opacity(0.3),
                            lineWidth: isDragOver ? 2 : 0.5 // Subtle border when not dragging
                        )
                )
        )
        .onTapGesture(perform: onTap)
    }
}

struct FileListDropZoneView: View {
    @ObservedObject var fileManager: FileOperationManager
    @Binding var isDragOver: Bool
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            FileListHeaderView(fileCount: fileManager.droppedFileItems.count) {
                fileManager.clearAllFiles()
            }
            .padding(MacOSDesignSystem.Spacing.medium)
            
            Divider()
            
            // File list
            ScrollView {
                LazyVStack(spacing: MacOSDesignSystem.Spacing.xsmall) {
                    ForEach($fileManager.droppedFileItems) { $item in
                        FileListItemView(item: $item, fileManager: fileManager)
                            .transition(.opacity.combined(with: .scale))
                    }
                }
                .padding(MacOSDesignSystem.Spacing.medium)
            }
            .frame(maxHeight: 400)
        }
        .background(
            RoundedRectangle(cornerRadius: MacOSDesignSystem.CornerRadius.xlarge)
                .fill(MacOSDesignSystem.Colors.inputBackground) // Lighter background
                .overlay(
                    RoundedRectangle(cornerRadius: MacOSDesignSystem.CornerRadius.xlarge)
                        .stroke(MacOSDesignSystem.Colors.border.opacity(0.5), lineWidth: 0.5) // Lighter border
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: MacOSDesignSystem.CornerRadius.xlarge)
                .stroke(
                    isDragOver ? MacOSDesignSystem.Colors.primary.opacity(0.5) : Color.clear,
                    lineWidth: 2
                )
        )
    }
}

struct FileListHeaderView: View {
    let fileCount: Int
    let onClear: () -> Void
    
    var body: some View {
        HStack {
            Label("\(fileCount) file(s) ready", systemImage: "doc.text")
                .font(MacOSDesignSystem.Typography.body)
                .foregroundColor(MacOSDesignSystem.Colors.textSecondary)
            
            Spacer()
            
            Button(action: onClear) {
                Image(systemName: "trash")
                    .font(.system(size: 12))
            }
            .buttonStyle(PlainButtonStyle())
            .foregroundColor(MacOSDesignSystem.Colors.error)
            .help("Clear all files")
        }
    }
}