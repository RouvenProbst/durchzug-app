#if DEBUG
import SwiftUI

private struct OverviewLayoutDraft: View {
    @ScaledMetric(relativeTo: .title) private var brandSize = 28

    var body: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 18) {
                HStack {
                    Image("LuftstromLogo")
                        .resizable()
                        .frame(width: 42, height: 42)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                    Spacer()
                    Text("DurchZug")
                        .font(.system(size: brandSize, weight: .semibold, design: .serif))
                    Spacer()
                    Image(systemName: "gearshape")
                        .font(.title3.weight(.semibold))
                        .frame(width: 42, height: 42)
                        .background(.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 8))
                }

                HStack(spacing: 8) {
                    Text("195 Tage")
                        .font(.system(.largeTitle, design: .rounded).weight(.bold))
                    Text("rauchfrei")
                        .font(.system(.title2, design: .rounded).weight(.medium))
                        .foregroundStyle(.white.opacity(0.76))
                    Spacer(minLength: 0)
                }

                StreakDraft()

                HStack(spacing: 14) {
                    Button("Mein Fortschritt", systemImage: "arrow.right") {}
                        .buttonStyle(.borderedProminent)
                        .tint(RauchfreiDesign.trail)
                        .foregroundStyle(RauchfreiDesign.forest)
                    Spacer()
                    LevelRingDraft()
                }
            }
            .foregroundStyle(.white)
            .padding(20)
            .background(RauchfreiDesign.forest)

            VStack(spacing: 10) {
                HStack(spacing: 10) {
                    overviewTile("Situationen", systemImage: "flag.fill")
                    overviewTile("Hilfsmittel", systemImage: "hand.raised.fill")
                }
                HStack(spacing: 10) {
                    overviewTile("Belohnungen", systemImage: "gift.fill")
                    overviewTile("Mein Körper", systemImage: "heart.text.square.fill")
                }
                HStack {
                    Text("Datenschutz")
                        .font(.footnote)
                        .foregroundStyle(RauchfreiDesign.accent)
                    Spacer()
                }
                .padding(.top, 5)
            }
            .padding(16)
            .background(RauchfreiDesign.canvas)

            Spacer(minLength: 0)
        }
    }

    private func overviewTile(_ title: String, systemImage: String) -> some View {
        HStack(spacing: RauchfreiDesign.iconGap) {
            Image(systemName: systemImage)
                .frame(width: 24)
                .foregroundStyle(RauchfreiDesign.accent)
            Text(title)
                .font(.subheadline.weight(.semibold))
        }
        .padding(.horizontal, RauchfreiDesign.iconGap)
        .frame(maxWidth: .infinity, minHeight: 64, alignment: .leading)
        .background(RauchfreiDesign.surface, in: RoundedRectangle(cornerRadius: 8))
    }
}

private struct StreakDraft: View {
    private let labels = ["M1", "M2", "M3", "M4", "M5", "M6", "M7", "M8", "M9", "M10", "M11", "M12"]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Streak").font(.caption.weight(.semibold))
                Spacer()
                Text("Monate").font(.caption2).foregroundStyle(.white.opacity(0.68))
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 5), count: 6), spacing: 6) {
                ForEach(Array(labels.enumerated()), id: \.offset) { index, label in
                    VStack(spacing: 3) {
                        RoundedRectangle(cornerRadius: 3)
                            .fill(index < 6 ? RauchfreiDesign.trail : .white.opacity(0.13))
                            .frame(height: 13)
                        Text(label)
                            .font(.system(size: 9, weight: .medium))
                            .foregroundStyle(.white.opacity(index < 6 ? 0.9 : 0.42))
                    }
                }
            }
        }
        .padding(10)
        .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 8))
    }
}

private struct LevelRingDraft: View {
    var body: some View {
        VStack(spacing: 5) {
            ZStack {
                Circle().stroke(.white.opacity(0.16), lineWidth: 8)
                Circle()
                    .trim(from: 0, to: 0.74)
                    .stroke(RauchfreiDesign.trail, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                VStack(spacing: 0) {
                    Text("Level").font(.caption2.weight(.semibold))
                    Text("12").font(.title2.weight(.bold))
                }
            }
            .frame(width: 76, height: 76)
            Text("74 / 100 Punkte")
                .font(.caption2.weight(.medium))
                .foregroundStyle(.white.opacity(0.8))
        }
    }
}

#Preview("Übersicht Entwurf", traits: .fixedLayout(width: 390, height: 844)) {
    OverviewLayoutDraft()
}
#endif
