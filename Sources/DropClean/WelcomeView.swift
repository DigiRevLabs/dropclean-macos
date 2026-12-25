import SwiftUI

struct WelcomeView: View {
    let onContinue: () -> Void

    var body: some View {
        ZStack {
            RadialGradient(
                colors: [DropTheme.emerald.opacity(0.20), Color.clear],
                center: .top,
                startRadius: 10,
                endRadius: 260
            )
            .ignoresSafeArea()

            VStack(spacing: 18) {
                ZStack {
                    Circle()
                        .fill(DropTheme.emerald.opacity(0.15))
                        .frame(width: 64, height: 64)
                    Image(systemName: "shield.lefthalf.filled.badge.checkmark")
                        .font(.system(size: 28, weight: .bold))
                        .foregroundStyle(DropTheme.emerald)
                        .shadow(color: DropTheme.emerald.opacity(0.55), radius: 8)
                }
                .padding(.top, 6)

                VStack(spacing: 6) {
                    Text("Welcome to DropClean")
                        .font(.system(size: 19, weight: .bold))
                    Text("OFFLINE COMPRESSOR & EXIF SCRUBBER • DIGIREVLABS")
                        .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                        .tracking(1.1)
                        .foregroundStyle(DropTheme.emerald)
                }

                VStack(alignment: .leading, spacing: 11) {
                    row(
                        icon: "arrow.down.doc.fill",
                        title: "Drag & drop onto your menu bar or HUD",
                        subtitle: "Instantly shrink HEIC, PNG, JPG, WebP, TIFF, and PDF files without opening a browser."
                    )
                    row(
                        icon: "location.slash.fill",
                        title: "Scrub GPS & EXIF metadata automatically",
                        subtitle: "Strips GPS coordinates, camera serial/model, timestamps, and PDF author tags while keeping orientation upright."
                    )
                    row(
                        icon: "cpu",
                        title: "100% offline with Apple ImageIO & PDFKit",
                        subtitle: "Never upload private photos, receipts, or IDs to ad-riddled web converters again."
                    )
                }
                .padding(14)
                .background(DropTheme.surface)
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(DropTheme.border, lineWidth: 1)
                )
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                Button(action: onContinue) {
                    HStack(spacing: 6) {
                        Text("Open DropClean")
                            .font(.system(size: 13, weight: .semibold))
                        Image(systemName: "arrow.right")
                            .font(.system(size: 12, weight: .bold))
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 38)
                    .background(DropTheme.emerald)
                    .foregroundStyle(Color.black)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .shadow(color: DropTheme.emerald.opacity(0.32), radius: 10, y: 3)
                }
                .buttonStyle(.plain)
                .keyboardShortcut(.return, modifiers: [])
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 20)
        }
        .frame(width: 400)
        .background(DropTheme.background)
        .foregroundStyle(DropTheme.textPrimary)
    }

    private func row(icon: String, title: String, subtitle: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(DropTheme.emerald)
                .frame(width: 24, height: 24)
                .background(DropTheme.emerald.opacity(0.13))
                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 12, weight: .semibold))
                Text(subtitle)
                    .font(.system(size: 11))
                    .foregroundStyle(DropTheme.textMuted)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}
