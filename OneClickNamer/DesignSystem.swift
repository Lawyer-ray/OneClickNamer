import SwiftUI

// Modern macOS Design System
public struct MacOSDesignSystem {
    
    // MARK: - Colors (macOS Monterey+ Style)
    public struct Colors {
        // Primary accent colors
        public static let primary = Color.accentColor
        public static let primaryHover = Color.accentColor.opacity(0.8)
        
        // Semantic colors
        public static let success = Color(NSColor.systemGreen)
        public static let warning = Color(NSColor.systemOrange)
        public static let error = Color(NSColor.systemRed)
        
        // Background colors following macOS design - LIGHTER for better aesthetics
        public static let background = Color(NSColor.windowBackgroundColor)
        public static let backgroundElevated = Color(NSColor.controlBackgroundColor)
        public static let backgroundSecondary = Color(NSColor.controlBackgroundColor) // Lighter than underPageBackgroundColor
        public static let backgroundTertiary = Color(NSColor.underPageBackgroundColor)
        
        // Text colors
        public static let textPrimary = Color(NSColor.labelColor)
        public static let textSecondary = Color(NSColor.secondaryLabelColor)
        public static let textTertiary = Color(NSColor.tertiaryLabelColor)
        
        // Border and separator colors
        public static let border = Color(NSColor.separatorColor)
        public static let borderStrong = Color(NSColor.gridColor)
        
        // Drag and drop colors - LIGHTER for better aesthetics
        public static let dropZoneBackground = Color(NSColor.controlBackgroundColor).opacity(0.3) // Much lighter
        public static let dropZoneBorder = Color.accentColor
        public static let dropZoneBorderActive = Color.accentColor.opacity(0.6)
        
        // Input field colors - LIGHTER for better contrast
        public static let inputBackground = Color(NSColor.textBackgroundColor)
        public static let inputBackgroundSecondary = Color(NSColor.controlBackgroundColor)
        
        // Hover/selection colors - LIGHTER
        public static let hoverBackground = Color(NSColor.controlBackgroundColor).opacity(0.5)
        public static let selectionBackground = Color(NSColor.selectedControlColor).opacity(0.1)
    }
    
    // MARK: - Typography
    public struct Typography {
        // Title styles
        public static let largeTitle = Font.system(size: 28, weight: .bold, design: .default)
        public static let title1 = Font.system(size: 22, weight: .semibold, design: .default)
        public static let title2 = Font.system(size: 17, weight: .semibold, design: .default)
        public static let title3 = Font.system(size: 15, weight: .semibold, design: .default)
        
        // Body styles
        public static let bodyLarge = Font.system(size: 16, weight: .regular, design: .default)
        public static let body = Font.system(size: 14, weight: .regular, design: .default)
        public static let bodySmall = Font.system(size: 12, weight: .regular, design: .default)
        public static let caption = Font.system(size: 11, weight: .regular, design: .default)
        
        // Mono space for technical content
        public static let mono = Font.system(size: 13, weight: .regular, design: .monospaced)
    }
    
    // MARK: - Spacing
    public struct Spacing {
        public static let xxsmall: CGFloat = 2
        public static let xsmall: CGFloat = 4
        public static let small: CGFloat = 8
        public static let medium: CGFloat = 12
        public static let large: CGFloat = 16
        public static let xlarge: CGFloat = 20
        public static let xxlarge: CGFloat = 24
        public static let xxxlarge: CGFloat = 32
    }
    
    // MARK: - Corner Radius
    public struct CornerRadius {
        public static let small: CGFloat = 4
        public static let medium: CGFloat = 6
        public static let large: CGFloat = 8
        public static let xlarge: CGFloat = 12
        public static let circular: CGFloat = 999
    }
    
    // MARK: - Shadows
    public struct Shadows {
        public static func small(color: Color = Color.black.opacity(0.1), radius: CGFloat = 2, x: CGFloat = 0, y: CGFloat = 1) -> (color: Color, radius: CGFloat, x: CGFloat, y: CGFloat) {
            return (color: color, radius: radius, x: x, y: y)
        }
        
        public static func medium(color: Color = Color.black.opacity(0.15), radius: CGFloat = 4, x: CGFloat = 0, y: CGFloat = 2) -> (color: Color, radius: CGFloat, x: CGFloat, y: CGFloat) {
            return (color: color, radius: radius, x: x, y: y)
        }
        
        public static func large(color: Color = Color.black.opacity(0.2), radius: CGFloat = 8, x: CGFloat = 0, y: CGFloat = 4) -> (color: Color, radius: CGFloat, x: CGFloat, y: CGFloat) {
            return (color: color, radius: radius, x: x, y: y)
        }
    }
    
    // MARK: - Animations
    public struct Animations {
        public static let quick = Animation.easeInOut(duration: 0.2)
        public static let standard = Animation.easeInOut(duration: 0.3)
        public static let smooth = Animation.easeInOut(duration: 0.4)
    }
}

// MARK: - View Extensions
extension View {
    // Apply macOS style card
    func macOSCard() -> some View {
        self
            .padding(MacOSDesignSystem.Spacing.medium)
            .background(MacOSDesignSystem.Colors.backgroundElevated)
            .cornerRadius(MacOSDesignSystem.CornerRadius.large)
            .shadow(
                color: MacOSDesignSystem.Shadows.small().color,
                radius: MacOSDesignSystem.Shadows.small().radius,
                x: MacOSDesignSystem.Shadows.small().x,
                y: MacOSDesignSystem.Shadows.small().y
            )
    }
    
    // Apply macOS button style
    func macOSButton(prominent: Bool = false) -> some View {
        self
            .padding(.horizontal, MacOSDesignSystem.Spacing.large)
            .padding(.vertical, MacOSDesignSystem.Spacing.small)
            .background(prominent ? MacOSDesignSystem.Colors.primary : MacOSDesignSystem.Colors.backgroundElevated)
            .foregroundColor(prominent ? .white : MacOSDesignSystem.Colors.textPrimary)
            .cornerRadius(MacOSDesignSystem.CornerRadius.medium)
            .overlay(
                RoundedRectangle(cornerRadius: MacOSDesignSystem.CornerRadius.medium)
                    .stroke(MacOSDesignSystem.Colors.border, lineWidth: prominent ? 0 : 0.5)
            )
    }
    
    // Apply hover effect
    func macOSHoverEffect() -> some View {
        self
            .onHover { isHovering in
                withAnimation(MacOSDesignSystem.Animations.quick) {
                    // Hover effects will be handled by the view itself
                }
            }
    }
}