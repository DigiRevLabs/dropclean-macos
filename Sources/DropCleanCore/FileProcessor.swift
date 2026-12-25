import AppKit
import CoreGraphics
import CoreImage
import Foundation
import ImageIO
import PDFKit
import UniformTypeIdentifiers

public enum DropCleanError: LocalizedError, Sendable {
    case unsupportedFileType(String)
    case unreadableSource
    case encodingFailed
    case writeFailed

    public var errorDescription: String? {
        switch self {
        case .unsupportedFileType(let ext): return "Unsupported file type: .\(ext)"
        case .unreadableSource: return "Could not read input file"
        case .encodingFailed: return "Failed to encode optimized output"
        case .writeFailed: return "Failed to write cleaned file to disk"
        }
    }
}

public enum FileProcessor {
    public static let supportedImageExtensions: Set<String> = [
        "jpg", "jpeg", "png", "heic", "heif", "webp", "tiff", "tif", "bmp", "gif"
    ]

    public static func isSupported(url: URL) -> Bool {
        let ext = url.pathExtension.lowercased()
        return ext == "pdf" || supportedImageExtensions.contains(ext)
    }

    public static func processFile(at sourceURL: URL, options: CompressionOptions) -> ProcessedFileResult {
        let start = CFAbsoluteTimeGetCurrent()
        let originalBytes = fileSize(at: sourceURL)
        let beforeAudit = MetadataInspector.inspect(url: sourceURL)
        let ext = sourceURL.pathExtension.lowercased()

        do {
            let (outputURL, formatLabel): (URL, String)
            if ext == "pdf" {
                outputURL = try processPDF(at: sourceURL, options: options)
                formatLabel = "PDF"
            } else if supportedImageExtensions.contains(ext) {
                (outputURL, formatLabel) = try processImage(at: sourceURL, options: options)
            } else {
                throw DropCleanError.unsupportedFileType(ext)
            }

            let outputBytes = fileSize(at: outputURL)
            let afterAudit = MetadataInspector.inspect(url: outputURL)
            let elapsedMs = max(1, Int(((CFAbsoluteTimeGetCurrent() - start) * 1000.0).rounded()))

            return ProcessedFileResult(
                sourceURL: sourceURL,
                outputURL: outputURL,
                fileName: outputURL.lastPathComponent,
                formatLabel: formatLabel,
                originalBytes: originalBytes,
                outputBytes: outputBytes,
                beforeAudit: beforeAudit,
                afterAudit: afterAudit,
                durationMs: elapsedMs
            )
        } catch {
            let elapsedMs = max(1, Int(((CFAbsoluteTimeGetCurrent() - start) * 1000.0).rounded()))
            return ProcessedFileResult(
                sourceURL: sourceURL,
                outputURL: nil,
                fileName: sourceURL.lastPathComponent,
                formatLabel: ext.uppercased(),
                originalBytes: originalBytes,
                outputBytes: originalBytes,
                beforeAudit: beforeAudit,
                afterAudit: beforeAudit,
                durationMs: elapsedMs,
                errorMessage: error.localizedDescription
            )
        }
    }

    private static func processImage(at sourceURL: URL, options: CompressionOptions) throws -> (URL, String) {
        guard let imageSource = CGImageSourceCreateWithURL(sourceURL as CFURL, nil) else {
            throw DropCleanError.unreadableSource
        }

        // Resolve target format and extension
        let (targetUTType, targetExt, formatLabel) = resolveImageFormat(sourceURL: sourceURL, requested: options.imageFormat)

        // Decode with upright orientation baked in (and optional thumbnail resize)
        let decodedImage: CGImage
        let sourceProps = CGImageSourceCopyPropertiesAtIndex(imageSource, 0, nil) as? [CFString: Any]
        let srcW = (sourceProps?[kCGImagePropertyPixelWidth] as? Int) ?? 0
        let srcH = (sourceProps?[kCGImagePropertyPixelHeight] as? Int) ?? 0
        let srcMax = max(srcW, srcH)

        if options.resizePreset != .original {
            let maxPx = srcMax > 0 ? min(srcMax, options.resizePreset.rawValue) : options.resizePreset.rawValue
            let thumbOpts: [CFString: Any] = [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceThumbnailMaxPixelSize: maxPx,
                kCGImageSourceCreateThumbnailWithTransform: true,
                kCGImageSourceShouldCacheImmediately: true
            ]
            guard let resized = CGImageSourceCreateThumbnailAtIndex(imageSource, 0, thumbOpts as CFDictionary) else {
                throw DropCleanError.unreadableSource
            }
            decodedImage = resized
        } else if srcMax > 0 {
            // Bake EXIF orientation via ImageIO transform without downscaling
            let uprightOpts: [CFString: Any] = [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceThumbnailMaxPixelSize: srcMax,
                kCGImageSourceCreateThumbnailWithTransform: true,
                kCGImageSourceShouldCacheImmediately: true
            ]
            if let upright = CGImageSourceCreateThumbnailAtIndex(imageSource, 0, uprightOpts as CFDictionary) {
                decodedImage = upright
            } else if let fallback = CGImageSourceCreateImageAtIndex(imageSource, 0, nil) {
                decodedImage = fallback
            } else {
                throw DropCleanError.unreadableSource
            }
        } else if let fallback = CGImageSourceCreateImageAtIndex(imageSource, 0, nil) {
            decodedImage = fallback
        } else {
            throw DropCleanError.unreadableSource
        }

        // Flatten alpha channel onto white if converting to opaque JPEG
        let finalImage: CGImage = (targetUTType == .jpeg && hasAlpha(decodedImage))
            ? flattenAlphaToWhite(decodedImage) ?? decodedImage
            : decodedImage

        let outputURL = resolveDestinationURL(
            sourceURL: sourceURL,
            newExtension: targetExt,
            destinationMode: options.destinationMode
        )

        let tempURL = outputURL.deletingLastPathComponent()
            .appendingPathComponent(".\(UUID().uuidString).tmp.\(targetExt)")
        defer { try? FileManager.default.removeItem(at: tempURL) }

        guard let destination = CGImageDestinationCreateWithURL(
            tempURL as CFURL,
            targetUTType.identifier as CFString,
            1,
            nil
        ) else {
            throw DropCleanError.encodingFailed
        }

        var destProps: [CFString: Any] = [:]
        if targetUTType == .jpeg || targetUTType == .heic {
            destProps[kCGImageDestinationLossyCompressionQuality] = options.quality
        }

        // Because we encode from a fresh pixel CGImage, omitting metadata dictionaries guarantees
        // zero GPS/EXIF/TIFF/IPTC/MakerApple tags when stripMetadata is true.
        if !options.stripMetadata, let origProps = sourceProps {
            for (k, v) in origProps where k != kCGImagePropertyOrientation {
                destProps[k] = v
            }
        }

        CGImageDestinationAddImage(destination, finalImage, destProps.isEmpty ? nil : (destProps as CFDictionary))
        guard CGImageDestinationFinalize(destination) else {
            throw DropCleanError.encodingFailed
        }

        try replaceOrMove(tempURL: tempURL, to: outputURL, overwrite: options.destinationMode == .overwriteOriginal)
        return (outputURL, formatLabel)
    }

    private static func processPDF(at sourceURL: URL, options: CompressionOptions) throws -> URL {
        guard let sourceDoc = PDFDocument(url: sourceURL) else {
            throw DropCleanError.unreadableSource
        }

        let outputURL = resolveDestinationURL(
            sourceURL: sourceURL,
            newExtension: "pdf",
            destinationMode: options.destinationMode
        )
        let tempURL = outputURL.deletingLastPathComponent()
            .appendingPathComponent(".\(UUID().uuidString).tmp.pdf")
        defer { try? FileManager.default.removeItem(at: tempURL) }

        switch options.pdfMode {
        case .metadataOnly:
            if options.stripMetadata {
                sourceDoc.documentAttributes = [:]
            }
            guard sourceDoc.write(to: tempURL) else {
                throw DropCleanError.writeFailed
            }

        case .web150dpi, .print200dpi:
            let dpi: CGFloat = options.pdfMode == .web150dpi ? 150.0 : 200.0
            let scale = dpi / 72.0
            let newDoc = PDFDocument()
            let pageCount = sourceDoc.pageCount

            for index in 0..<pageCount {
                guard let page = sourceDoc.page(at: index) else { continue }
                let bounds = page.bounds(for: .mediaBox)
                let pixelW = max(1, Int((bounds.width * scale).rounded()))
                let pixelH = max(1, Int((bounds.height * scale).rounded()))

                guard let cs = CGColorSpace(name: CGColorSpace.sRGB),
                      let ctx = CGContext(
                          data: nil,
                          width: pixelW,
                          height: pixelH,
                          bitsPerComponent: 8,
                          bytesPerRow: 0,
                          space: cs,
                          bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
                      ) else { continue }

                ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
                ctx.fill(CGRect(x: 0, y: 0, width: pixelW, height: pixelH))
                ctx.scaleBy(x: scale, y: scale)
                ctx.translateBy(x: -bounds.origin.x, y: -bounds.origin.y)
                page.draw(with: .mediaBox, to: ctx)

                guard let cgImage = ctx.makeImage() else { continue }
                let jpegData = NSMutableData()
                if let imgDest = CGImageDestinationCreateWithData(jpegData, UTType.jpeg.identifier as CFString, 1, nil) {
                    let imgProps: [CFString: Any] = [
                        kCGImageDestinationLossyCompressionQuality: options.quality
                    ]
                    CGImageDestinationAddImage(imgDest, cgImage, imgProps as CFDictionary)
                    CGImageDestinationFinalize(imgDest)
                }

                if let nsImage = NSImage(data: jpegData as Data), let newPage = PDFPage(image: nsImage) {
                    newDoc.insert(newPage, at: newDoc.pageCount)
                }
            }

            newDoc.documentAttributes = [:]
            guard newDoc.pageCount > 0, newDoc.write(to: tempURL) else {
                throw DropCleanError.encodingFailed
            }
        }

        // Extra pass with CGPDFContext when stripMetadata is true so Quartz doesn't leave default Producer/Creator metadata
        if options.stripMetadata, let cleanedDoc = PDFDocument(url: tempURL) {
            cleanedDoc.documentAttributes = [:]
            _ = cleanedDoc.write(to: tempURL)
        }

        try replaceOrMove(tempURL: tempURL, to: outputURL, overwrite: options.destinationMode == .overwriteOriginal)
        return outputURL
    }

    private static func resolveImageFormat(sourceURL: URL, requested: OutputImageFormat) -> (UTType, String, String) {
        if let ut = requested.utType, let ext = requested.fileExtension {
            return (ut, ext, requested.title)
        }
        let ext = sourceURL.pathExtension.lowercased()
        switch ext {
        case "png": return (.png, "png", "PNG")
        case "heic", "heif": return (.heic, "heic", "HEIC")
        case "tiff", "tif": return (.tiff, "tiff", "TIFF")
        default: return (.jpeg, "jpg", "JPG")
        }
    }

    private static func resolveDestinationURL(
        sourceURL: URL,
        newExtension: String,
        destinationMode: OutputDestinationMode
    ) -> URL {
        let dir = sourceURL.deletingLastPathComponent()
        let baseName = sourceURL.deletingPathExtension().lastPathComponent
        if destinationMode == .overwriteOriginal {
            return dir.appendingPathComponent("\(baseName).\(newExtension)")
        }

        var candidate = dir.appendingPathComponent("\(baseName)-clean.\(newExtension)")
        var suffix = 2
        while FileManager.default.fileExists(atPath: candidate.path) {
            candidate = dir.appendingPathComponent("\(baseName)-clean-\(suffix).\(newExtension)")
            suffix += 1
        }
        return candidate
    }

    private static func replaceOrMove(tempURL: URL, to destURL: URL, overwrite: Bool) throws {
        let fm = FileManager.default
        if overwrite, fm.fileExists(atPath: destURL.path) {
            _ = try fm.replaceItemAt(destURL, withItemAt: tempURL)
        } else {
            if fm.fileExists(atPath: destURL.path) {
                try fm.removeItem(at: destURL)
            }
            try fm.moveItem(at: tempURL, to: destURL)
        }
    }

    private static func hasAlpha(_ image: CGImage) -> Bool {
        switch image.alphaInfo {
        case .first, .last, .premultipliedFirst, .premultipliedLast: return true
        default: return false
        }
    }

    private static func flattenAlphaToWhite(_ image: CGImage) -> CGImage? {
        guard let cs = CGColorSpace(name: CGColorSpace.sRGB),
              let ctx = CGContext(
                  data: nil,
                  width: image.width,
                  height: image.height,
                  bitsPerComponent: 8,
                  bytesPerRow: 0,
                  space: cs,
                  bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
              ) else { return nil }
        ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
        ctx.fill(CGRect(x: 0, y: 0, width: image.width, height: image.height))
        ctx.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        return ctx.makeImage()
    }

    public static func fileSize(at url: URL) -> Int64 {
        let values = try? url.resourceValues(forKeys: [.fileSizeKey])
        return Int64(values?.fileSize ?? 0)
    }
}
