import SwiftUI

enum RauchfreiDesign {
    static let iconGap: CGFloat = 12
    static let accent = adaptive(0x16675C, dark: 0x8ADACA)
    static let canvas = adaptive(0xEFF5F3, dark: 0x141E1C)
    static let surface = adaptive(0xFFFFFF, dark: 0x202E2A)
    static let softAccent = adaptive(0xDCEDE8, dark: 0x29443C)
    static let trail = Color(red: 1, green: 0.77, blue: 0.39)
    static let star = adaptive(0x956000, dark: 0xFFC463)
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
    let onConfigure: () -> Void
    let pendingPoints: Int
    let onOpen: () -> Void
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ScaledMetric(relativeTo: .title) private var brandSize = 33

    private var isCompact: Bool { horizontalSizeClass == .compact && UIScreen.main.bounds.width < 380 }
    private var useCompactTextScale: Bool { isCompact && dynamicTypeSize >= .large }
    private var controlSize: CGFloat { isCompact ? 52 : 76 }
    private var headerSize: CGFloat { isCompact ? 28 : 44 }
    private var horizontalPadding: CGFloat { isCompact ? 16 : 20 }

    var body: some View {
        TimelineView(.everyMinute) { clock in
            let now = max(clock.date, Date.now)
            let level = LevelProgress(points: progress.points(at: now) - pendingPoints)
            let days = progress.daysRauchfrei(at: now)
            VStack(alignment: .leading, spacing: isCompact ? 12 : 16) {
                HStack {
                    Image("LuftstromLogo")
                        .resizable()
                        .frame(width: headerSize, height: headerSize)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                        .overlay { RoundedRectangle(cornerRadius: 8).strokeBorder(.white.opacity(0.22)) }
                        .accessibilityHidden(true)
                    Spacer(minLength: 0)
                    Button(action: onConfigure) {
                        Image(systemName: "gearshape")
                            .font(isCompact ? .subheadline.weight(.semibold) : .title3.weight(.semibold))
                            .frame(width: 44, height: 44)
                            .background(.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 8))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Konfiguration")
                }
                .overlay {
                    Text("DurchZug")
                        .font(.system(size: isCompact ? min(24, brandSize) : brandSize,
                                      weight: .semibold, design: .serif))
                        .minimumScaleFactor(0.8)
                        .accessibilityAddTraits(.isHeader)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text("\(days) \(days == 1 ? "Tag Rauchfrei" : "Tage Rauchfrei")")
                        .font(useCompactTextScale ? .title3.weight(.bold) : isCompact ? .title2.weight(.bold) : .largeTitle.weight(.bold))
                        .minimumScaleFactor(0.68)
                        .lineLimit(1)
                    if let savings = progress.consumption?.estimatedSavings(after: days) {
                        Text("Geschätzt gespart: \(savings, format: .currency(code: "EUR"))")
                            .font(isCompact ? .caption : .footnote)
                            .foregroundStyle(.white.opacity(0.76))
                    }
                }
                .padding(.top, 4)

                if progress.streakStartedAt != nil {
                    StreakCalendar(progress: progress, now: now)
                }

                HStack(alignment: .center, spacing: isCompact ? 8 : 12) {
                    Button(action: onOpen) {
                        HStack(spacing: isCompact ? 8 : 12) {
                            Image(systemName: "arrow.right")
                                .font(isCompact ? .footnote.weight(.bold) : .title3.weight(.bold))
                                .frame(width: isCompact ? 16 : 24)
                                .accessibilityHidden(true)
                            Text(progress.streakStartedAt == nil ? "Rauchfrei-Start wählen" : "Mein Fortschritt")
                                .multilineTextAlignment(.leading)
                                .lineLimit(2)
                                .minimumScaleFactor(0.82)
                        }
                        .font(isCompact ? .footnote.weight(.semibold) : .headline.weight(.semibold))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .frame(height: controlSize)
                        .padding(.horizontal, isCompact ? 12 : 16)
                        .foregroundStyle(RauchfreiDesign.forest)
                        .background(RauchfreiDesign.trail, in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("journeyAction")

                    levelRing(level, diameter: controlSize)
                        .fixedSize()
                }
            }
            .foregroundStyle(.white)
            .padding(.horizontal, horizontalPadding)
            .padding(.vertical, isCompact ? 14 : 18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                JourneyAirflow()
                    .accessibilityHidden(true)
            }
        }
    }

    private func levelRing(_ level: LevelProgress, diameter: CGFloat) -> some View {
        let fraction = Double(level.earned) / Double(max(1, level.required))
        let lineWidth: CGFloat = diameter < 70 ? 6 : 8
        return ZStack {
            Circle().stroke(.white.opacity(0.16), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: fraction)
                .stroke(RauchfreiDesign.trail, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
            VStack(spacing: 0) {
                Text("Level").font(.caption2.weight(.semibold))
                Text("\(level.level)")
                    .font(isCompact ? .headline.weight(.bold) : .title2.weight(.bold))
            }
        }
        .frame(width: diameter, height: diameter)
        .background {
            GeometryReader { geometry in
                Color.clear.preference(key: JourneyBarFrame.self, value: geometry.frame(in: .named("journey")))
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Level \(level.level), \(level.earned) von \(level.required) Punkten")
    }
}

private struct StreakCalendar: View {
    private struct Entry: Identifiable {
        let id: Int
        let title: String
        let completed: Bool
        let current: Bool
    }

    let progress: QuitProgress
    let now: Date

    var body: some View {
        let display = entries
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Streak").font(.caption.weight(.semibold))
                Spacer()
                Text(display.label).font(.caption2).foregroundStyle(.white.opacity(0.68))
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 5), count: 7), spacing: 6) {
                ForEach(display.entries) { entry in
                    VStack(spacing: 3) {
                        RoundedRectangle(cornerRadius: 3)
                            .fill(entry.completed ? RauchfreiDesign.trail : .white.opacity(0.13))
                            .overlay {
                                if entry.current {
                                    RoundedRectangle(cornerRadius: 3)
                                        .stroke(RauchfreiDesign.trail, lineWidth: 1.5)
                                }
                            }
                            .frame(height: 13)
                        Text(entry.title)
                            .font(.system(size: 9, weight: .medium))
                            .foregroundStyle(.white.opacity(entry.completed || entry.current ? 0.9 : 0.42))
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(entry.title), \(entry.completed ? "abgeschlossen" : entry.current ? "aktuell" : "offen")")
                }
            }
        }
        .padding(10)
        .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 8))
    }

    private var entries: (label: String, entries: [Entry]) {
        guard let start = progress.streakStartedAt else { return ("", []) }
        let days = progress.daysRauchfrei(at: now)
        if days < 14 {
            return ("Tage", (0..<14).map { index in
                Entry(id: index, title: "\(index + 1)", completed: index < days, current: index == days)
            })
        }

        if days < 84 {
            let current = days / 7
            let first = max(0, current - 11)
            return ("Wochen", (0..<12).map { offset in
                let index = first + offset
                return Entry(id: index, title: "W\(index + 1)", completed: index < current, current: index == current)
            })
        }

        let calendar = progress.calendar
        if let month = calendar.dateComponents([.month], from: start, to: now).month, days < 365 {
            let first = max(0, month - 11)
            return ("Monate", (0..<12).map { offset in
                let index = first + offset
                let date = calendar.date(byAdding: .month, value: index, to: start) ?? start
                return Entry(id: index, title: date.formatted(.dateTime.month(.abbreviated)),
                             completed: index < month, current: index == month)
            })
        }

        let year = calendar.dateComponents([.year], from: start, to: now).year ?? 0
        let first = max(0, year - 5)
        return ("Jahre", (0..<6).map { offset in
            let index = first + offset
            let date = calendar.date(byAdding: .year, value: index, to: start) ?? start
            return Entry(id: index, title: date.formatted(.dateTime.year()), completed: index < year, current: index == year)
        })
    }
}

struct JourneyBarFrame: PreferenceKey {
    static let defaultValue: CGRect? = nil
    static func reduce(value: inout CGRect?, nextValue: () -> CGRect?) { value = nextValue() ?? value }
}

struct SituationStarFrames: PreferenceKey {
    static let defaultValue: [UUID: CGRect] = [:]
    static func reduce(value: inout [UUID: CGRect], nextValue: () -> [UUID: CGRect]) {
        value.merge(nextValue(), uniquingKeysWith: { _, latest in latest })
    }
}

private struct JourneyAirflow: View {
    var body: some View {
        Canvas { context, size in
            let bounds = CGRect(origin: .zero, size: size)
            context.fill(Path(bounds), with: .color(RauchfreiDesign.forest))
            let air = Color(red: 0.36, green: 0.77, blue: 0.66)
            func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
                CGPoint(x: size.width * x, y: size.height * y)
            }
            for (offset, thickness, opacity) in [(0.0, 0.23, 0.25), (0.21, 0.12, 0.17), (0.36, 0.06, 0.15)] {
                let ribbon = Path { path in
                    path.move(to: point(-0.10, 0.83 + offset))
                    path.addCurve(to: point(1.08, 0.07 + offset),
                                  control1: point(0.50, 1.14 + offset), control2: point(0.55, 0.18 + offset))
                    path.addLine(to: point(1.08, 0.07 + offset + thickness))
                    path.addCurve(to: point(-0.10, 0.83 + offset),
                                  control1: point(0.66, 0.46 + offset), control2: point(0.48, 1.24 + offset))
                    path.closeSubpath()
                }
                context.fill(ribbon, with: .linearGradient(
                    Gradient(colors: [.clear, air.opacity(opacity)]),
                    startPoint: point(0.12, 0.85), endPoint: point(1, 0.25)
                ))
            }
        }
    }
}