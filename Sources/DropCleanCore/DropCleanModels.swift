import Foundation
import UniformTypeIdentifiers

public enum OutputImageFormat: String, CaseIterable, Codable, Sendable, Identifiable {
    case keepOriginal
    case jpeg
    case png
    case heic
    case tiff

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .keepOriginal: return "Auto"
        case .jpeg: return "JPG"
        case .png: return "PNG"
        case .heic: return "HEIC"
        case .tiff: return "TIFF"
        }
    }

    public var utType: UTType? {
        switch self {
        case .keepOriginal: return nil
        case .jpeg: return .jpeg
        case .png: return .png
        case .heic: return .heic
        case .tiff: return .tiff
        }
    }

    public var fileExtension: String? {
        switch self {
        case .keepOriginal: return nil
        case .jpeg: return "jpg"
        case .png: return "png"
        case .heic: return "heic"
        case .tiff: return "tiff"
        }
    }
}

public enum ResizePreset: Int, CaseIterable, Codable, Sendable, Identifiable {
    case original = 0
    case max2560 = 2560
    case max1920 = 1920
    case max1280 = 1280

    public var id: Int { rawValue }

    public var title: String {
        switch self {
        case .original: return "Original"
        case .max2560: return "2560px"
        case .max1920: return "1920px"
        case .max1280: return "1280px"
        }
    }
}

public enum PDFCompressionMode: String, CaseIterable, Codable, Sendable, Identifiable {
    case web150dpi
    case print200dpi
    case metadataOnly

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .web150dpi: return "Compact 150 DPI"
        case .print200dpi: return "Crisp 200 DPI"
        case .metadataOnly: return "Strip Meta Only"
        }
    }
}

public enum OutputDestinationMode: String, CaseIterable, Codable, Sendable, Identifiable {
    case alongside
    case overwriteOriginal

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .alongside: return "Save as -clean"
        case .overwriteOriginal: return "Replace Original"
        }
    }
}

public struct CompressionOptions: Codable, Sendable, Equatable {
    public var imageFormat: OutputImageFormat
    public var quality: Double
    public var stripMetadata: Bool
    public var resizePreset: ResizePreset
    public var pdfMode: PDFCompressionMode
    public var destinationMode: OutputDestinationMode

    public init(
        imageFormat: OutputImageFormat = .jpeg,
        quality: Double = 0.80,
        stripMetadata: Bool = true,
        resizePreset: ResizePreset = .original,
        pdfMode: PDFCompressionMode = .web150dpi,
        destinationMode: OutputDestinationMode = .alongside
    ) {
        self.imageFormat = imageFormat
        self.quality = min(0.98, max(0.35, quality))
        self.stripMetadata = stripMetadata
        self.resizePreset = resizePreset
        self.pdfMode = pdfMode
        self.destinationMode = destinationMode
    }
}

public struct MetadataAudit: Codable, Sendable, Equatable {
    public let hasGPS: Bool
    public let cameraModel: String?
    public let dateTaken: String?
    public let software: String?
    public let author: String?
    public let sensitiveTagCount: Int

    public init(
        hasGPS: Bool = false,
        cameraModel: String? = nil,
        dateTaken: String? = nil,
        software: String? = nil,
        author: String? = nil,
        sensitiveTagCount: Int = 0
    ) {
        self.hasGPS = hasGPS
        self.cameraModel = cameraModel
        self.dateTaken = dateTaken
        self.software = software
        self.author = author
        self.sensitiveTagCount = sensitiveTagCount
    }

    public var isClean: Bool {
        !hasGPS && sensitiveTagCount == 0
    }

    public var badges: [String] {
        var result: [String] = []
        if hasGPS { result.append("GPS") }
        if let cameraModel, !cameraModel.isEmpty { result.append(cameraModel) }
        if let author, !author.isEmpty { result.append("Author") }
        if dateTaken != nil { result.append("Timestamp") }
        if software != nil { result.append("Software") }
        return result
    }
}

public struct ProcessedFileResult: Identifiable, Sendable, Equatable {
    public let id: UUID
    public let sourceURL: URL
    public let outputURL: URL?
    public let fileName: String
    public let formatLabel: String
    public let originalBytes: Int64
    public let outputBytes: Int64
    public let beforeAudit: MetadataAudit
    public let afterAudit: MetadataAudit
    public let durationMs: Int
    public let errorMessage: String?

    public init(
        id: UUID = UUID(),
        sourceURL: URL,
        outputURL: URL?,
        fileName: String,
        formatLabel: String,
        originalBytes: Int64,
        outputBytes: Int64,
        beforeAudit: MetadataAudit,
        afterAudit: MetadataAudit,
        durationMs: Int,
        errorMessage: String? = nil
    ) {
        self.id = id
        self.sourceURL = sourceURL
        self.outputURL = outputURL
        self.fileName = fileName
        self.formatLabel = formatLabel
        self.originalBytes = originalBytes
        self.outputBytes = outputBytes
        self.beforeAudit = beforeAudit
        self.afterAudit = afterAudit
        self.durationMs = durationMs
        self.errorMessage = errorMessage
    }

    public var succeeded: Bool { errorMessage == nil && outputURL != nil }

    public var savedBytes: Int64 {
        max(0, originalBytes - outputBytes)
    }

    public var deltaPercent: Double {
        guard originalBytes > 0 else { return 0 }
        return (Double(originalBytes - outputBytes) / Double(originalBytes)) * 100.0
    }

    public var formattedOriginalSize: String {
        ByteCountFormatter.string(fromByteCount: originalBytes, countStyle: .file)
    }

    public var formattedOutputSize: String {
        ByteCountFormatter.string(fromByteCount: outputBytes, countStyle: .file)
    }

    public var strippedTagsCount: Int {
        max(0, beforeAudit.sensitiveTagCount - afterAudit.sensitiveTagCount)
    }
}
