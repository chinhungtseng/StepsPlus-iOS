import SwiftUI

struct PrivacyPolicySheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.appLanguage) private var lang

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.canvas.ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 18) {
                        headerBadge

                        policySection(
                            icon: "iphone.gen3",
                            tint: AppTheme.accent,
                            title: lang.str(.privacySectionOnDeviceTitle),
                            bodyText: lang.str(.privacySectionOnDeviceBody)
                        )

                        policySection(
                            icon: "heart.text.square.fill",
                            tint: AppTheme.destructive,
                            title: lang.str(.privacySectionHealthKitTitle),
                            bodyText: lang.str(.privacySectionHealthKitBody)
                        )

                        policySection(
                            icon: "slider.horizontal.3",
                            tint: AppTheme.accentSecondary,
                            title: lang.str(.privacySectionControlsTitle),
                            bodyText: lang.str(.privacySectionControlsBody)
                        )

                        policySection(
                            icon: "hand.raised.fill",
                            tint: AppTheme.warning,
                            title: lang.str(.privacySectionNoTrackingTitle),
                            bodyText: lang.str(.privacySectionNoTrackingBody)
                        )
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 12)
                    .padding(.bottom, 32)
                }
            }
            .navigationTitle(lang.str(.privacyPolicy))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(lang.str(.done)) {
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .accessibilityIdentifier("privacyPolicy.doneButton")
                }
            }
        }
        .accessibilityIdentifier("privacyPolicy.sheet")
    }

    private var headerBadge: some View {
        HStack(spacing: 14) {
            IconBadge(systemName: "lock.shield.fill", tint: AppTheme.accent, size: 42)

            VStack(alignment: .leading, spacing: 4) {
                Text(lang.str(.privacyBadgeTitle))
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundStyle(AppTheme.ink)
                    .accessibilityIdentifier("privacyPolicy.badgeTitle")
                Text(lang.str(.privacyBadgeSubtitle))
                    .font(.system(size: 12.5))
                    .foregroundStyle(AppTheme.mutedInk)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .fancyCard(cornerRadius: 20, padding: 16)
    }

    private func policySection(
        icon: String,
        tint: Color,
        title: String,
        bodyText: String
    ) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                IconBadge(systemName: icon, tint: tint, size: 30)
                Text(title)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(AppTheme.ink)
            }

            Text(bodyText)
                .font(.system(size: 13.5))
                .foregroundStyle(AppTheme.mutedInk)
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .fancyCard(cornerRadius: 18, padding: 16)
    }
}
