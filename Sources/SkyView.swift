import SwiftUI

/// The sky above the text: the moon goes dark and the stars come out as the reading goes on.
struct SkyView: View {
    let progress: Double

    private static let stars: [(x: CGFloat, y: CGFloat, r: CGFloat)] = [
        (0.08, 0.30, 2.0), (0.62, 0.22, 1.5), (0.30, 0.66, 1.8), (0.86, 0.62, 2.2), (0.46, 0.34, 1.2),
        (0.18, 0.78, 1.4), (0.72, 0.74, 1.6), (0.93, 0.20, 1.3), (0.38, 0.14, 2.0), (0.54, 0.80, 1.4),
        (0.03, 0.62, 1.2), (0.79, 0.36, 1.8), (0.24, 0.24, 1.3), (0.67, 0.52, 1.1), (0.42, 0.90, 1.6)
    ]

    var body: some View {
        Canvas { context, size in
            let lit = Int((progress * Double(Self.stars.count)).rounded())
            for (i, star) in Self.stars.enumerated() {
                let on = i < lit
                let r = on ? star.r * 1.5 : star.r * 0.8
                let rect = CGRect(x: star.x * size.width - r, y: star.y * size.height - r, width: r * 2, height: r * 2)
                context.fill(Path(ellipseIn: rect), with: .color(.silver.opacity(on ? 0.95 : 0.14)))
            }
        }
        .overlay {
            Image(systemName: "moon.fill")
                .font(.system(size: 34))
                .foregroundStyle(Color.silver.opacity(1 - 0.72 * progress))
                .shadow(color: .lavender.opacity(0.8 * (1 - progress)), radius: 14)
        }
        .accessibilityElement()
        .accessibilityLabel("התקדמות בקריאה")
        .accessibilityValue(String(Int((progress * 100).rounded())) + " אחוז")
        .accessibilityIdentifier("sky")
    }
}
