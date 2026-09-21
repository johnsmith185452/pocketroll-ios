import SwiftUI

enum PocketTheme {
    static let graphite = Color(red: 0.065, green: 0.071, blue: 0.075)
    static let housing = Color(red: 0.12, green: 0.13, blue: 0.14)
    static let paper = Color(red: 0.94, green: 0.92, blue: 0.86)
    static let secondary = Color(red: 0.65, green: 0.66, blue: 0.64)
    static let accent = Color(red: 0.84, green: 0.69, blue: 0.43)
    static let hairline = paper.opacity(0.20)

    enum Space {
        static let compact: CGFloat = 8
        static let regular: CGFloat = 16
        static let section: CGFloat = 24
        static let outer: CGFloat = 28
    }

    static let minimumTouchTarget: CGFloat = 44
}
