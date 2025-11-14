import SwiftUI

// 主题颜色结构体
public struct ThemeColors {
    // 主要颜色 - 简化方案
    public static let primary: Color = .blue
    
    // 功能色
    public static let success: Color = Color(red: 0.0, green: 0.7, blue: 0.15)
    public static let warning: Color = Color(red: 1.0, green: 0.5, blue: 0.0)
    public static let error: Color = Color(red: 0.95, green: 0.25, blue: 0.25)
    
    // 背景颜色 - 简化方案
    public static let background: Color = Color(red: 0.96, green: 0.97, blue: 0.98)
    public static let backgroundSecondary: Color = .white
    
    // 文字颜色
    public static let textPrimary: Color = Color(red: 0.11, green: 0.13, blue: 0.16)
    public static let textSecondary: Color = Color(red: 0.53, green: 0.56, blue: 0.61)
    
    // 边框颜色
    public static let border: Color = Color(red: 0.9, green: 0.9, blue: 0.92)
    
    // 阴影颜色 - 简化阴影效果
    public static let shadow: Color = Color(red: 0.0, green: 0.0, blue: 0.0, opacity: 0.1)
}