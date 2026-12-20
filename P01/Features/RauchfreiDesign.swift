import SwiftUI

enum RauchfreiDesign {
    static let iconGap: CGFloat = 12
    static let accent = adaptive(0x16675C, dark: 0x8ADACA)
    static let canvas = adaptive(0xEFF5F3, dark: 0x141E1C)
    static let surface = adaptive(0xFFFFFF, dark: 0x202E2A)
    static let softAccent = adaptive(0xDCEDE8, dark: 0x29443C)
    static let trail = Color(red: 1, green: 0.77, blue: 0.39)
    static let forest = Color(red: 0.07, green: 0.23, blue: 0.21)

    private static func adaptive(_ light: UInt32, dark: UInt32) -> Color {
        Color(uiColor: UIColor { traits in
            let hex = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: Double((hex >> 16) & 255) / 255,
                           green: Double((hex >> 8) & 255) / 255,
                           blue: Double(hex & 255) / 255, alpha: 1)
        })
    }
}

extension View {
    func progressSurface(_ fraction: Double) -> some View {
        background {
            GeometryReader { geometry in
                Rectangle().fill(RauchfreiDesign.surface)
                    .overlay(alignment: .leading) {
                        Rectangle().fill(RauchfreiDesign.softAccent)
                            .frame(width: geometry.size.width * min(1, max(0, fraction)))
                    }
            }
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .accessibilityHidden(true)
        }
    }

    func rauchfreiList() -> some View {
        scrollContentBackground(.hidden)
            .background(RauchfreiDesign.canvas)
    }
}

struct JourneySummary: View {
    let progress: QuitProgress
    let onOpen: () -> Void
    @ScaledMetric(relativeTo: .title) private var brandSize = 33

    var body: some View {
        TimelineView(.everyMinute) { clock in
            let now = max(clock.date, Date.now)
            let level = LevelProgress(points: progress.points(at: now))
            let days = progress.daysRauchfrei(at: now)
            VStack(alignment: .leading, spacing: 12) {
                Label("Rauchfrei", systemImage: "leaf.fill")
                    .font(.system(size: brandSize, weight: .semibold, design: .serif))
                    .accessibilityAddTraits(.isHeader)
                if progress.streakStartedAt == nil {
                    Text("Dein nächster Schritt").font(.headline)
                } else {
                    Text(days == 0 ? "Heute geht’s los" : days == 1 ? "1 rauchfreier Tag" : "\(days) rauchfreie Tage")
                        .font(.headline)
                }
                let fraction = Double(level.earned) / Double(level.required)
                ProgressView(value: fraction) {
                    Text("Level \(level.level)")
                } currentValueLabel: {
                    Text("\(level.earned) / \(level.required) Punkte")
                }
                .tint(RauchfreiDesign.trail)
                .font(.subheadline.weight(.medium))
                Button(action: onOpen) {
                    HStack(spacing: RauchfreiDesign.iconGap) {
                        Image(systemName: "arrow.right").frame(width: 20).accessibilityHidden(true)
                        Text(progress.streakStartedAt == nil ? "Rauchfrei-Start wählen" : "Mein Fortschritt")
                    }
                        .font(.subheadline.weight(.semibold))
                        .padding(.horizontal, RauchfreiDesign.iconGap)
                        .frame(minHeight: 44)
                        .foregroundStyle(RauchfreiDesign.forest)
                        .background(RauchfreiDesign.trail, in: RoundedRectangle(cornerRadius: 8))
                }
                    .buttonStyle(.plain)
                .accessibilityIdentifier("journeyAction")
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 20)
            .padding(.vertical, 18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                JourneyLandscape()
                    .accessibilityHidden(true)
            }
        }
    }
}

private struct JourneyLandscape: View {
    var body: some View {
        Canvas { context, size in
            let bounds = CGRect(origin: .zero, size: size)
            context.fill(Path(bounds), with: .color(RauchfreiDesign.forest))
            let ridgeColors = [Color(red: 0.16, green: 0.39, blue: 0.35),
                               Color(red: 0.12, green: 0.31, blue: 0.28)]
            for (index, color) in ridgeColors.enumerated() {
                let offset = Double(index) * 0.23
                let ridge = Path { path in
                    path.move(to: CGPoint(x: size.width * 0.37, y: size.height))
                    path.addQuadCurve(to: CGPoint(x: size.width * 0.77, y: size.height * (0.48 + offset)),
                                      control: CGPoint(x: size.width * 0.66, y: size.height * (0.91 + offset)))
                    path.addQuadCurve(to: CGPoint(x: size.width, y: size.height * (0.16 + offset)),
                                      control: CGPoint(x: size.width * 0.92, y: size.height * (0.24 + offset)))
                    path.addLine(to: CGPoint(x: size.width, y: size.height))
                    path.closeSubpath()
                }
                context.fill(ridge, with: .color(color))
            }
        }
    }
}