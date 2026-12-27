import AppKit
import DropCleanCore
import SwiftUI
import UniformTypeIdentifiers

struct DropCleanView: View {
    @ObservedObject var manager: DropCleanManager
    let isWindowMode: Bool
    var isFloating: Binding<Bool>? = nil
    var onOpenMainWindow: (() -> Void)? = nil

    @State private var isTargeted = false
    @State private var showAdvanced = false

    var body: some View {
        ZStack(alignment: .bottom) {
            RadialGradient(
                colors: [DropTheme.emerald.opacity(isTargeted ? 0.28 : 0.14), Color.clear],
                center: .top,
                startRadius: 8,
                endRadius: 240
            )
            .ignoresSafeArea()

            VStack(spacing: 12) {
                headerBar
                    .padding(.horizontal, 14)
                    .padding(.top, isWindowMode ? 10 : 12)

                dropZone
                    .padding(.horizontal, 14)

                controlsPanel
                    .padding(.horizontal, 14)

                resultsSection
                    .padding(.horizontal, 14)

                footerBar
                    .padding(.horizontal, 14)
                    .padding(.bottom, 10)
            }

            if let toast = manager.lastToastMessage {
                HStack(spacing: 6) {
                    Image(systemName: "checkmark.shield.fill")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(DropTheme.emerald)
                    Text(toast)
                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(DropTheme.surfaceElevated)
                .overlay(Capsule().stroke(DropTheme.emerald.opacity(0.45), lineWidth: 1))
                .clipShape(Capsule())
                .shadow(color: .black.opacity(0.45), radius: 10, y: 4)
                .padding(.bottom, 34)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .frame(width: isWindowMode ? 440 : 390, height: isWindowMode ? 570 : 535)
        .background(DropTheme.background)
        .foregroundStyle(DropTheme.textPrimary)
        .animation(.easeOut(duration: 0.18), value: isTargeted)
        .animation(.easeOut(duration: 0.18), value: manager.lastToastMessage)
        .animation(.easeOut(duration: 0.18), value: showAdvanced)
    }

    private var headerBar: some View {
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: 6) {
                    Circle()
                        .fill(DropTheme.emerald)
                        .frame(width: 7, height: 7)
                        .shadow(color: DropTheme.emerald.opacity(0.8), radius: 5)
                    Text("DROPCLEAN")
                        .font(.system(size: 12, weight: .bold, design: .monospaced))
                        .tracking(1.6)
                    Text("OFFLINE")
                        .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                        .padding(.horizontal, 5)
                        .padding(.vertical, 2)
                        .background(DropTheme.emerald.opacity(0.16))
                        .foregroundStyle(DropTheme.emerald)
                        .clipShape(RoundedRectangle(cornerRadius: 4))
                }
                Button {
                    if let url = URL(string: "https://digirevlabs.com") {
                        NSWorkspace.shared.open(url)
                    }
                } label: {
                    Text("by DigiRevLabs")
                        .font(.system(size: 9.5, design: .monospaced))
                        .foregroundStyle(DropTheme.emerald.opacity(0.85))
                }
                .buttonStyle(.plain)
            }

            Spacer()

            if isWindowMode, let floating = isFloating {
                Button {
                    floating.wrappedValue.toggle()
                } label: {
                    Image(systemName: floating.wrappedValue ? "pin.fill" : "pin")
                        .font(.system(size: 11, weight: .semibold))
                        .frame(width: 26, height: 26)
                        .background(floating.wrappedValue ? DropTheme.emerald.opacity(0.18) : DropTheme.surface)
                        .foregroundStyle(floating.wrappedValue ? DropTheme.emerald : DropTheme.textMuted)
                        .clipShape(RoundedRectangle(cornerRadius: 7))
                }
                .buttonStyle(.plain)
                .help("Pin DropClean above other windows for easy drag-and-drop")
            } else if let openMain = onOpenMainWindow {
                Button(action: openMain) {
                    Image(systemName: "macwindow.on.rectangle")
                        .font(.system(size: 11, weight: .semibold))
                        .frame(width: 26, height: 26)
                        .background(DropTheme.surface)
                        .foregroundStyle(DropTheme.textMuted)
                        .clipShape(RoundedRectangle(cornerRadius: 7))
                }
                .buttonStyle(.plain)
                .help("Open floating drop window")
            }

            Button {
                NSApp.terminate(nil)
            } label: {
                Image(systemName: "power")
                    .font(.system(size: 11, weight: .semibold))
                    .frame(width: 26, height: 26)
                    .background(DropTheme.surface)
                    .foregroundStyle(DropTheme.textMuted)
                    .clipShape(RoundedRectangle(cornerRadius: 7))
            }
            .buttonStyle(.plain)
            .help("Quit DropClean")
        }
    }

    private var dropZone: some View {
        VStack(spacing: 8) {
            ZStack {
                Circle()
                    .fill(DropTheme.emerald.opacity(isTargeted ? 0.25 : 0.13))
                    .frame(width: 46, height: 46)
                if manager.isProcessing {
                    ProgressView()
                        .controlSize(.small)
                } else {
                    Image(systemName: isTargeted ? "arrow.down.circle.fill" : "arrow.down.doc.fill")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundStyle(DropTheme.emerald)
                }
            }

            Text(
                manager.isProcessing
                    ? "Cleaning \(manager.activeFileCount) file(s) locally..."
                    : (isTargeted ? "Release to Compress & Strip Metadata" : "Drop Images or PDFs Here")
            )
            .font(.system(size: 13, weight: .semibold))

            Text("HEIC · JPG · PNG · WebP · TIFF · PDF — 100% On-Device")
                .font(.system(size: 10, design: .monospaced))
                .foregroundStyle(DropTheme.textMuted)

            Button(action: pickFiles) {
                Text("Choose Files...")
                    .font(.system(size: 11, weight: .bold))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 5)
                    .background(DropTheme.emerald)
                    .foregroundStyle(Color.black)
                    .clipShape(Capsule())
            }
            .buttonStyle(.plain)
            .padding(.top, 2)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .background(isTargeted ? DropTheme.emerald.opacity(0.09) : DropTheme.surface)
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(
                    isTargeted ? DropTheme.emerald : DropTheme.emerald.opacity(0.35),
                    style: StrokeStyle(lineWidth: isTargeted ? 2 : 1.3, dash: [6, 5])
                )
        )
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .onDrop(of: [UTType.fileURL], isTargeted: $isTargeted) { providers in
            handleDrop(providers: providers)
        }
    }

    private var controlsPanel: some View {
        VStack(spacing: 10) {
            // Format picker
            HStack {
                Text("FORMAT")
                    .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(DropTheme.textMuted)
                Spacer()
                HStack(spacing: 4) {
                    ForEach(OutputImageFormat.allCases) { fmt in
                        let selected = manager.options.imageFormat == fmt
                        Button {
                            manager.options.imageFormat = fmt
                        } label: {
                            Text(fmt.title)
                                .font(.system(size: 10, weight: .bold, design: .monospaced))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(selected ? DropTheme.emerald : DropTheme.background)
                                .foregroundStyle(selected ? Color.black : DropTheme.textMuted)
                                .clipShape(RoundedRectangle(cornerRadius: 6))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            // Quality slider
            VStack(spacing: 4) {
                HStack {
                    Text("QUALITY")
                        .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(DropTheme.textMuted)
                    Spacer()
                    Text("\(Int((manager.options.quality * 100).rounded()))%")
                        .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(DropTheme.emerald)
                }
                Slider(value: $manager.options.quality, in: 0.40...0.95, step: 0.05)
                    .tint(DropTheme.emerald)
            }

            // Strip metadata + Advanced toggle
            HStack {
                Toggle(isOn: $manager.options.stripMetadata) {
                    HStack(spacing: 5) {
                        Image(systemName: "location.slash.fill")
                            .font(.system(size: 10))
                            .foregroundStyle(DropTheme.emerald)
                        Text("Strip GPS, EXIF & Author")
                            .font(.system(size: 11.5, weight: .semibold))
                    }
                }
                .toggleStyle(.switch)
                .controlSize(.small)

                Spacer()

                Button {
                    showAdvanced.toggle()
                } label: {
                    HStack(spacing: 3) {
                        Text(showAdvanced ? "Less" : "More")
                            .font(.system(size: 10, weight: .semibold, design: .monospaced))
                        Image(systemName: showAdvanced ? "chevron.up" : "chevron.down")
                            .font(.system(size: 8.5, weight: .bold))
                    }
                    .foregroundStyle(DropTheme.cyan)
                }
                .buttonStyle(.plain)
            }

            if showAdvanced {
                Divider().overlay(DropTheme.border)
                HStack {
                    Text("MAX WIDTH")
                        .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(DropTheme.textMuted)
                    Spacer()
                    Picker("", selection: $manager.options.resizePreset) {
                        ForEach(ResizePreset.allCases) { p in
                            Text(p.title).tag(p)
                        }
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 225)
                }

                HStack {
                    Text("PDF MODE")
                        .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(DropTheme.textMuted)
                    Spacer()
                    Picker("", selection: $manager.options.pdfMode) {
                        ForEach(PDFCompressionMode.allCases) { mode in
                            Text(mode.title).tag(mode)
                        }
                    }
                    .pickerStyle(.menu)
                    .frame(width: 165)
                }

                HStack {
                    Text("OUTPUT")
                        .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(DropTheme.textMuted)
                    Spacer()
                    Picker("", selection: $manager.options.destinationMode) {
                        ForEach(OutputDestinationMode.allCases) { dest in
                            Text(dest.title).tag(dest)
                        }
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 225)
                }
            }
        }
        .padding(12)
        .background(DropTheme.surface)
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(DropTheme.border, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private var resultsSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("RECENTLY CLEANED (\(manager.results.count))")
                    .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                    .tracking(1.2)
                    .foregroundStyle(DropTheme.textMuted)
                Spacer()
                if !manager.results.isEmpty {
                    Button("Clear") {
                        manager.clearHistory()
                    }
                    .buttonStyle(.plain)
                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
                    .foregroundStyle(DropTheme.textMuted)
                }
            }

            if manager.results.isEmpty {
                HStack(spacing: 8) {
                    Image(systemName: "lock.shield")
                        .foregroundStyle(DropTheme.emerald.opacity(0.8))
                    Text("Zero uploads. Every dropped file shows before/after size and GPS/EXIF privacy audit here.")
                        .font(.system(size: 11))
                        .foregroundStyle(DropTheme.textMuted)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(10)
                .background(DropTheme.surface.opacity(0.6))
                .clipShape(RoundedRectangle(cornerRadius: 9))
            } else {
                ScrollView {
                    LazyVStack(spacing: 6) {
                        ForEach(manager.results) { res in
                            ResultRow(
                                result: res,
                                onReveal: {
                                    if let url = res.outputURL { manager.revealInFinder(url) }
                                },
                                onCopy: {
                                    if let url = res.outputURL { manager.copyFileToClipboard(url) }
                                }
                            )
                        }
                    }
                }
            }
        }
        .frame(maxHeight: .infinity)
    }

    private var footerBar: some View {
        HStack {
            Text("Saved \(manager.formattedTotalSaved) across \(manager.totalFilesCleanedAllTime) files")
                .font(.system(size: 10, design: .monospaced))
                .foregroundStyle(DropTheme.textMuted)
            Spacer()
            Text("Zero telemetry • MIT")
                .font(.system(size: 10, design: .monospaced))
                .foregroundStyle(DropTheme.emerald.opacity(0.8))
        }
    }

    private func pickFiles() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = true
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        panel.allowedContentTypes = [.image, .pdf, .heic, .png, .jpeg, .tiff, .webP]
        if panel.runModal() == .OK {
            manager.process(urls: panel.urls)
        }
    }

    private func handleDrop(providers: [NSItemProvider]) -> Bool {
        let group = DispatchGroup()
        let collector = URLCollector()

        for provider in providers where provider.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) {
            group.enter()
            provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { item, _ in
                defer { group.leave() }
                if let data = item as? Data, let url = URL(dataRepresentation: data, relativeTo: nil) {
                    collector.append(url)
                } else if let url = item as? URL {
                    collector.append(url)
                }
            }
        }

        group.notify(queue: .main) {
            let urls = collector.all()
            if !urls.isEmpty {
                manager.process(urls: urls)
            }
        }
        return true
    }
}

private final class URLCollector: @unchecked Sendable {
    private let lock = NSLock()
    private var urls: [URL] = []

    func append(_ url: URL) {
        lock.lock()
        urls.append(url)
        lock.unlock()
    }

    func all() -> [URL] {
        lock.lock()
        defer { lock.unlock() }
        return urls
    }
}

private struct ResultRow: View {
    let result: ProcessedFileResult
    let onReveal: () -> Void
    let onCopy: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 5) {
                    Text(result.fileName)
                        .font(.system(size: 11.5, weight: .semibold))
                        .lineLimit(1)
                    Text(result.formatLabel)
                        .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                        .padding(.horizontal, 4)
                        .padding(.vertical, 1)
                        .background(DropTheme.cyan.opacity(0.15))
                        .foregroundStyle(DropTheme.cyan)
                        .clipShape(RoundedRectangle(cornerRadius: 4))
                }

                if let err = result.errorMessage {
                    Text(err)
                        .font(.system(size: 10))
                        .foregroundStyle(DropTheme.rose)
                } else {
                    HStack(spacing: 6) {
                        Text("\(result.formattedOriginalSize) → \(result.formattedOutputSize)")
                            .font(.system(size: 10, design: .monospaced))
                            .foregroundStyle(DropTheme.textMuted)

                        let pct = Int(result.deltaPercent.rounded())
                        if pct > 0 {
                            Text("-\(pct)%")
                                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                .foregroundStyle(DropTheme.emerald)
                        }

                        if result.beforeAudit.hasGPS && !result.afterAudit.hasGPS {
                            Text("GPS SCRUBBED")
                                .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                                .padding(.horizontal, 4)
                                .padding(.vertical, 1)
                                .background(DropTheme.emerald.opacity(0.16))
                                .foregroundStyle(DropTheme.emerald)
                                .clipShape(RoundedRectangle(cornerRadius: 3))
                        } else if result.strippedTagsCount > 0 {
                            Text("\(result.strippedTagsCount) TAGS SCRUBBED")
                                .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                                .foregroundStyle(DropTheme.emerald)
                        }
                    }
                }
            }

            Spacer()

            if result.succeeded {
                HStack(spacing: 4) {
                    Button(action: onCopy) {
                        Image(systemName: "doc.on.doc")
                            .font(.system(size: 10.5))
                            .frame(width: 24, height: 24)
                            .background(Color.white.opacity(0.06))
                            .foregroundStyle(DropTheme.textPrimary)
                            .clipShape(RoundedRectangle(cornerRadius: 6))
                    }
                    .buttonStyle(.plain)
                    .help("Copy cleaned file")

                    Button(action: onReveal) {
                        Image(systemName: "folder")
                            .font(.system(size: 10.5))
                            .frame(width: 24, height: 24)
                            .background(DropTheme.emerald.opacity(0.15))
                            .foregroundStyle(DropTheme.emerald)
                            .clipShape(RoundedRectangle(cornerRadius: 6))
                    }
                    .buttonStyle(.plain)
                    .help("Reveal in Finder")
                }
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(DropTheme.surface)
        .overlay(RoundedRectangle(cornerRadius: 9).stroke(DropTheme.border, lineWidth: 1))
        .clipShape(RoundedRectangle(cornerRadius: 9))
    }
}
