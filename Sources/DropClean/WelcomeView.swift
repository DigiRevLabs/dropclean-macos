import SwiftUI

struct WelcomeView: View {
    let onContinue: () -> Void

    var body: some View {
        ZStack {
            VStack(spacing: 18) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(DropTheme.surface)
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .stroke(DropTheme.border, lineWidth: 1)
                        )
                        .frame(width: 56, height: 56)
                    Image(systemName: "shield.lefthalf.filled.badge.checkmark")
                        .font(.system(size: 24, weight: .semibold))
                        .foregroundStyle(DropTheme.emerald)
                }
                .padding(.top, 8)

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
                    .frame(height: 36)
                    .background(DropTheme.textPrimary)
                    .foregroundStyle(DropTheme.background)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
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
