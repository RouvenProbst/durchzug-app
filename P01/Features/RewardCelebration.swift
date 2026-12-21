import SwiftUI

struct RewardCelebration: View {
    let reward: Reward
    let onDismiss: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var appeared = false

    var body: some View {
        ZStack {
            Color.black.opacity(0.22).ignoresSafeArea()
            VStack(spacing: 18) {
                ZStack {
                    Circle().fill(RauchfreiDesign.trail).frame(width: 84, height: 84)
                    Image(systemName: reward.kind == .milestone ? "medal.fill" : "gift.fill")
                        .font(.system(size: 38, weight: .bold))
                        .foregroundStyle(RauchfreiDesign.forest)
                }
                .scaleEffect(appeared ? 1 : 0.55)
                Text("Belohnung erreicht")
                    .font(.title3.weight(.bold))
                Text(reward.displayName)
                    .font(.title2.weight(.bold))
                    .multilineTextAlignment(.center)
                Button("Weiter", action: onDismiss)
                    .buttonStyle(.borderedProminent)
                    .tint(RauchfreiDesign.accent)
            }
            .padding(28)
            .frame(maxWidth: 320)
            .background(RauchfreiDesign.surface, in: RoundedRectangle(cornerRadius: 8))
            .shadow(radius: 18, y: 10)
            .opacity(appeared ? 1 : 0)
            .offset(y: appeared ? 0 : 18)
        }
        .onAppear {
            withAnimation(reduceMotion ? nil : .spring(response: 0.45, dampingFraction: 0.72)) {
                appeared = true
            }
        }
        .accessibilityIdentifier("rewardCelebration")
        .accessibilityAddTraits(.isModal)
    }
}
