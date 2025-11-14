import SwiftUI
import Foundation
import AppKit
import UniformTypeIdentifiers

// Legacy components - kept for reference but not used in new UI
// These components have been replaced by the new modern design system

// MARK: - Legacy Error Banner (Deprecated)
struct LegacyErrorBanner: View {
    var message: String
    let onDismiss: () -> Void
    
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundColor(ThemeColors.error)
                .font(.system(size: 16))
            
            Text(message)
                .foregroundColor(ThemeColors.textPrimary)
                .font(.body)
                .lineLimit(2)
                .truncationMode(.tail)
            
            Spacer()
            
            Button(action: onDismiss) {
                Image(systemName: "xmark")
                    .foregroundColor(.secondary)
                    .font(.caption)
                    .padding(4)
            }
            .buttonStyle(.plain)
        }
        .padding(10)
        .background(ThemeColors.error.opacity(0.1))
        .cornerRadius(6)
        .border(ThemeColors.error, width: 1)
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
    }
}

// MARK: - Legacy Loading Overlay (Deprecated)
struct LegacyLoadingOverlay: View {
    var body: some View {
        ZStack {
            Color.black.opacity(0.5)
                .edgesIgnoringSafeArea(.all)
            
            VStack(spacing: 20) {
                ProgressView()
                    .progressViewStyle(CircularProgressViewStyle(tint: .white))
                    .scaleEffect(2.0)
                
                Text("处理中...")
                    .font(.headline)
                    .foregroundColor(.white)
            }
            .padding(40)
            .background(Color.secondary.opacity(0.9))
            .cornerRadius(16)
        }
        .transition(.opacity)
        .animation(.easeInOut, value: UUID())
    }
}

// MARK: - Legacy Empty State (Deprecated)
struct LegacyEmptyStateLayout: View {
    var onTapAction: (() -> Void)?
    
    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "folder.fill.badge.plus")
                .font(.system(size: 60))
                .foregroundColor(ThemeColors.primary)
                .onTapGesture { onTapAction?() }
                .contentShape(Rectangle())
            
            Text("拖放文件到此处")
                .font(.title3.weight(.medium))
                .foregroundColor(ThemeColors.textPrimary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
        .onTapGesture { onTapAction?() }
    }
}

// MARK: - Legacy Components Archive
// The following components have been replaced by modern equivalents:
// - FileStateLayout -> ModernDropZoneView
// - FileNameList -> FileListDropZoneView  
// - FileNameListItem -> FileListItemView
// - ButtonSection -> ActionButtonBar
// - TitleSection -> AppHeaderView
// - DropZoneView -> ModernDropZoneView
// - SettingsWindowView -> ModernSettingsView