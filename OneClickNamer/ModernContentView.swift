import SwiftUI
import UniformTypeIdentifiers
import Foundation
import AppKit

struct ModernContentView: View {
    // MARK: - State Management
    
    @StateObject private var fileManager = FileOperationManager()
    @StateObject private var settingsManager = SettingsManager()
    @ObservedObject private var debugManager = DebugManager.shared
    
    @State private var apiService: MoonshotService?
    @State private var showSettings = false
    @State private var processingStatus: ProcessingStatus = .idle
    @State private var processingProgress: Double = 0
    @State private var processingMessage = ""
    
    // MARK: - Body
    
    var body: some View {
        ZStack {
            // Main content
            VStack(spacing: 0) {
                // Header
                AppHeaderView(showSettings: $showSettings)
                
                Divider()
                
                // Main content area
                if fileManager.droppedFileItems.isEmpty {
                    EmptyStateView()
                } else {
                    FileProcessingView()
                }
                
                // Action bar
                if !fileManager.droppedFileItems.isEmpty {
                    ActionButtonBar(
                        fileCount: fileManager.droppedFileItems.count,
                        canProcess: canProcessFiles(),
                        isProcessing: processingStatus == .processing,
                        onProcess: processFiles,
                        onAddFiles: addFiles
                    )
                    .padding(MacOSDesignSystem.Spacing.large)
                }
            }
            .frame(minWidth: 700, minHeight: 500)
            
            // Settings overlay
            if showSettings {
                SettingsOverlay()
            }
            
            // Debug window overlay
            if debugManager.isDebugWindowVisible {
                DebugWindowOverlay()
            }
        }
        .background(MacOSDesignSystem.Colors.background)
        .onAppear(perform: onAppear)
    }
    
    // MARK: - View Components
    
    private func EmptyStateView() -> some View {
        VStack(spacing: MacOSDesignSystem.Spacing.xxlarge) {
            Spacer()
            
            ModernDropZoneView(
                fileManager: fileManager,
                onFilesDropped: handleFilesDropped,
                onEmptyStateTap: addFiles
            )
            
            Spacer()
        }
        .padding(MacOSDesignSystem.Spacing.xlarge)
    }
    
    private func FileProcessingView() -> some View {
        VStack(spacing: MacOSDesignSystem.Spacing.large) {
            // Status indicator
            if processingStatus != .idle {
                ProcessingStatusView(
                    status: processingStatus,
                    progress: processingProgress,
                    message: processingMessage
                )
                .padding(.horizontal, MacOSDesignSystem.Spacing.xlarge)
            }
            
            // File list
            ModernDropZoneView(
                fileManager: fileManager,
                onFilesDropped: handleFilesDropped,
                onEmptyStateTap: addFiles
            )
            .padding(.horizontal, MacOSDesignSystem.Spacing.xlarge)
        }
        .padding(.vertical, MacOSDesignSystem.Spacing.large)
    }
    
    private func SettingsOverlay() -> some View {
        ZStack {
            // Semi-transparent background
            Color.black.opacity(0.3)
                .edgesIgnoringSafeArea(.all)
                .onTapGesture { showSettings = false }
            
            // Settings view
            ModernSettingsView(
                settingsManager: settingsManager,
                isVisible: $showSettings
            )
            .padding()
        }
    }
    
    private func DebugWindowOverlay() -> some View {
        ZStack {
            Color.black.opacity(0.3)
                .edgesIgnoringSafeArea(.all)
                .onTapGesture {
                    debugManager.isDebugWindowVisible = false
                }
            
            DebugWindowView()
                .padding()
        }
    }
    
    // MARK: - Logic
    
    private func onAppear() {
        // Load settings
        settingsManager.loadSettings()
        // 采用Swift直连API，请确保禁用Python脚本
        settingsManager.usePythonScript = false
        settingsManager.saveSettings()
        
        // Initialize API service
        if !settingsManager.apiKey.isEmpty {
            apiService = MoonshotService(apiKey: settingsManager.apiKey.trimmingCharacters(in: .whitespacesAndNewlines))
        }
    }
    
    private func handleFilesDropped(_ urls: [URL]) {
        Task {
            for url in urls {
                _ = url.startAccessingSecurityScopedResource()
                await fileManager.addAndProcessFile(
                    url: url,
                    apiService: apiService,
                    logger: LogStore.shared
                )
            }
        }
    }
    
    private func addFiles() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = true
        panel.canChooseDirectories = false
        panel.allowedContentTypes = []
        
        if panel.runModal() == .OK {
            let urls = panel.urls
            urls.forEach { _ = $0.startAccessingSecurityScopedResource() }
            handleFilesDropped(urls)
        }
    }
    
    private func canProcessFiles() -> Bool {
        guard !fileManager.droppedFileItems.isEmpty else { return false }
        guard !fileManager.isProcessingFiles else { return false }
        
        return fileManager.droppedFileItems.allSatisfy { item in
            item.isValid && !item.newFileName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
    }
    
    private func processFiles() {
        guard apiService != nil else {
            showSettings = true
            return
        }
        
        processingStatus = .processing
        processingProgress = 0
        processingMessage = "Starting file processing..."
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            let result = fileManager.renameAllFiles()
            print("[Rename] success=\(result.success) error=\(result.error) messages=\(result.messages.joined(separator: "; "))")
            
            processingStatus = result.error > 0 ? 
                .error("\(result.error) files failed to rename") : 
                .completed
            
            if result.error == 0 {
                processingMessage = "Successfully renamed \(result.success) files"
            } else {
                processingMessage = "\(result.success) succeeded, \(result.error) failed"
            }
            
            // Hide status after delay
            DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
                processingStatus = .idle
            }
        }
    }
}

// MARK: - Preview

struct ModernContentView_Previews: PreviewProvider {
    static var previews: some View {
        ModernContentView()
            .frame(width: 800, height: 600)
    }
}
