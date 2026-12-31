import SwiftUI

/// Sizes the system has no name for, each decided once.
enum WindowSize {
    static let opening = CGSize(width: 900, height: 600)
    static let smallest = CGSize(width: 760, height: 480)
}

enum SidebarWidth {
    static let smallest: CGFloat = 220
    static let ideal: CGFloat = 260
    static let largest: CGFloat = 340
}

enum Spacing {
    /// Between the groups of the work area. Inside a group, stacks use their default spacing.
    static let group: CGFloat = 20
}
