import Foundation
import ImageIO
import PDFKit

public enum MetadataInspector {
    public static func inspect(url: URL) -> MetadataAudit {
        if url.pathExtension.lowercased() == "pdf" {
            return inspectPDF(url: url)
        }
        return inspectImage(url: url)
    }

    public static func inspectImage(url: URL) -> MetadataAudit {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let props = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any] else {
            return MetadataAudit()
        }

        let gpsDict = props[kCGImagePropertyGPSDictionary] as? [CFString: Any]
        let exifDict = props[kCGImagePropertyExifDictionary] as? [CFString: Any]
        let tiffDict = props[kCGImagePropertyTIFFDictionary] as? [CFString: Any]
        let iptcDict = props[kCGImagePropertyIPTCDictionary] as? [CFString: Any]
        let makerApple = props[kCGImagePropertyMakerAppleDictionary] as? [CFString: Any]

        let hasGPS = (gpsDict?.isEmpty == false)
        let make = (tiffDict?[kCGImagePropertyTIFFMake] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)
        let model = (tiffDict?[kCGImagePropertyTIFFModel] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)
        let camera: String?
        if let model, !model.isEmpty {
            if let make, !make.isEmpty, !model.lowercased().contains(make.lowercased()) {
                camera = "\(make) \(model)"
            } else {
                camera = model
            }
        } else {
            camera = make
        }

        let dateTaken = (exifDict?[kCGImagePropertyExifDateTimeOriginal] as? String)
            ?? (tiffDict?[kCGImagePropertyTIFFDateTime] as? String)
        let software = tiffDict?[kCGImagePropertyTIFFSoftware] as? String

        // Count only privacy-relevant EXIF/GPS/TIFF/IPTC/MakerApple tags (ignore neutral Orientation/XResolution/YResolution)
        let neutralTiffKeys: Set<String> = [
            kCGImagePropertyTIFFOrientation as String,
            kCGImagePropertyTIFFXResolution as String,
            kCGImagePropertyTIFFYResolution as String,
            kCGImagePropertyTIFFResolutionUnit as String
        ]
        let tiffSensitive = (tiffDict ?? [:]).keys.filter { !neutralTiffKeys.contains($0 as String) }.count
        let neutralExifKeys: Set<String> = [
            kCGImagePropertyExifColorSpace as String,
            kCGImagePropertyExifPixelXDimension as String,
            kCGImagePropertyExifPixelYDimension as String
        ]
        let exifSensitive = (exifDict ?? [:]).keys.filter { !neutralExifKeys.contains($0 as String) }.count

        let gpsCount: Int = gpsDict?.count ?? 0
        let iptcCount: Int = iptcDict?.count ?? 0
        let makerCount: Int = makerApple?.count ?? 0
        let totalSensitive: Int = gpsCount + exifSensitive + tiffSensitive + iptcCount + makerCount

        return MetadataAudit(
            hasGPS: hasGPS,
            cameraModel: camera,
            dateTaken: dateTaken,
            software: software,
            author: nil,
            sensitiveTagCount: totalSensitive
        )
    }

    public static func inspectPDF(url: URL) -> MetadataAudit {
        guard let doc = PDFDocument(url: url) else {
            return MetadataAudit()
        }
        let attrs = doc.documentAttributes ?? [:]
        let author = nonEmptyString(attrs[PDFDocumentAttribute.authorAttribute])
        let creator = nonEmptyString(attrs[PDFDocumentAttribute.creatorAttribute])
        let producer = nonEmptyString(attrs[PDFDocumentAttribute.producerAttribute])
        let title = nonEmptyString(attrs[PDFDocumentAttribute.titleAttribute])
        let subject = nonEmptyString(attrs[PDFDocumentAttribute.subjectAttribute])
        let keywords = attrs[PDFDocumentAttribute.keywordsAttribute]
        let hasKeywords: Bool = {
            if let arr = keywords as? [String] { return !arr.isEmpty }
            if let str = keywords as? String { return !str.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
            return false
        }()
        let creationDate = attrs[PDFDocumentAttribute.creationDateAttribute] != nil
        let modDate = attrs[PDFDocumentAttribute.modificationDateAttribute] != nil

        var sensitive = 0
        if author != nil { sensitive += 1 }
        if creator != nil { sensitive += 1 }
        if producer != nil { sensitive += 1 }
        if title != nil { sensitive += 1 }
        if subject != nil { sensitive += 1 }
        if hasKeywords { sensitive += 1 }
        if creationDate { sensitive += 1 }
        if modDate { sensitive += 1 }

        return MetadataAudit(
            hasGPS: false,
            cameraModel: nil,
            dateTaken: creationDate ? "PDF Date" : nil,
            software: creator ?? producer,
            author: author,
            sensitiveTagCount: sensitive
        )
    }

    private static func nonEmptyString(_ raw: Any?) -> String? {
        guard let s = raw as? String else { return nil }
        let trimmed = s.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}
