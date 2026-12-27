import AppKit
import Combine
import Foundation

@MainActor
public final class DropCleanManager: ObservableObject {
    @Published public var options: CompressionOptions = CompressionOptions()
    @Published public private(set) var results: [ProcessedFileResult] = []
    @Published public private(set) var isProcessing: Bool = false
    @Published public private(set) var activeFileCount: Int = 0
    @Published public private(set) var totalBytesSavedAllTime: Int64 = 0
    @Published public private(set) var totalFilesCleanedAllTime: Int = 0
    @Published public var lastToastMessage: String? = nil

    private static let savedBytesKey = "dropclean.totalBytesSaved"
    private static let filesCleanedKey = "dropclean.totalFilesCleaned"

    public init() {
        totalBytesSavedAllTime = Int64(UserDefaults.standard.integer(forKey: Self.savedBytesKey))
        totalFilesCleanedAllTime = UserDefaults.standard.integer(forKey: Self.filesCleanedKey)
    }

    public func process(urls: [URL]) {
        let supported = urls.filter { FileProcessor.isSupported(url: $0) }
        guard !supported.isEmpty else {
            showToast("Drop JPG, PNG, HEIC, WebP, TIFF, or PDF files")
            return
        }

        let currentOptions = options
        isProcessing = true
        activeFileCount = supported.count

        Task.detached(priority: .userInitiated) {
            var batch: [ProcessedFileResult] = []
            for url in supported {
                let res = FileProcessor.processFile(at: url, options: currentOptions)
                batch.append(res)
            }
            let finalBatch = batch
            await MainActor.run { [weak self] in
                guard let self else { return }
                self.results.insert(contentsOf: finalBatch.reversed(), at: 0)
                if self.results.count > 40 {
                    self.results = Array(self.results.prefix(40))
                }
                let successes = finalBatch.filter(\.succeeded)
                let saved = successes.reduce(Int64(0)) { $0 + $1.savedBytes }
                self.totalBytesSavedAllTime += saved
                self.totalFilesCleanedAllTime += successes.count
                UserDefaults.standard.set(Int(self.totalBytesSavedAllTime), forKey: Self.savedBytesKey)
                UserDefaults.standard.set(self.totalFilesCleanedAllTime, forKey: Self.filesCleanedKey)

                self.isProcessing = false
                self.activeFileCount = 0

                if successes.count == 1, let first = successes.first {
                    let pct = Int(first.deltaPercent.rounded())
                    if pct > 0 {
                        self.showToast("Cleaned \(first.fileName) (-\(pct)%)")
                    } else {
                        self.showToast("Metadata scrubbed: \(first.fileName)")
                    }
                } else if successes.count > 1 {
                    let savedStr = ByteCountFormatter.string(fromByteCount: saved, countStyle: .file)
                    self.showToast("Cleaned \(successes.count) files • Saved \(savedStr)")
                } else {
                    self.showToast("Could not process selected file(s)")
                }
            }
        }
    }

    public func clearHistory() {
        results.removeAll()
    }

    public func revealInFinder(_ url: URL) {
        NSWorkspace.shared.activateFileViewerSelecting([url])
    }

    public func copyFileToClipboard(_ url: URL) {
        let pb = NSPasteboard.general
        pb.clearContents()
        pb.writeObjects([url as NSURL])
        showToast("Copied cleaned file to clipboard")
    }

    public func showToast(_ message: String) {
        lastToastMessage = message
        Task { [weak self] in
            try? await Task.sleep(for: .seconds(2.2))
            if self?.lastToastMessage == message {
                self?.lastToastMessage = nil
            }
        }
    }

    public var formattedTotalSaved: String {
        ByteCountFormatter.string(fromByteCount: totalBytesSavedAllTime, countStyle: .file)
    }
}
