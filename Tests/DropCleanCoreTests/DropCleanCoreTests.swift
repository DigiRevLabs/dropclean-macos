import CoreGraphics
import Foundation
import ImageIO
import PDFKit
import Testing
import UniformTypeIdentifiers
@testable import DropCleanCore

struct DropCleanCoreTests {
    private func createSampleImageWithGPS(at url: URL, width: Int = 800, height: Int = 600) throws {
        let cs = CGColorSpaceCreateDeviceRGB()
        guard let ctx = CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: cs,
            bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
        ) else {
            fatalError("Failed to create CGContext")
        }

        // Paint colorful gradient rectangles so JPEG/PNG compression has real data
        for i in 0..<20 {
            let frac = CGFloat(i) / 20.0
            ctx.setFillColor(CGColor(red: frac, green: 1.0 - frac, blue: 0.55, alpha: 1.0))
            ctx.fill(CGRect(x: CGFloat(i) * CGFloat(width) / 20.0, y: 0, width: CGFloat(width) / 20.0, height: CGFloat(height)))
        }
        guard let cgImg = ctx.makeImage(),
              let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.jpeg.identifier as CFString, 1, nil) else {
            fatalError("Failed to create JPEG destination")
        }

        let props: [CFString: Any] = [
            kCGImageDestinationLossyCompressionQuality: 0.98,
            kCGImagePropertyGPSDictionary: [
                kCGImagePropertyGPSLatitude: 43.6532,
                kCGImagePropertyGPSLatitudeRef: "N",
                kCGImagePropertyGPSLongitude: 79.3832,
                kCGImagePropertyGPSLongitudeRef: "W"
            ],
            kCGImagePropertyTIFFDictionary: [
                kCGImagePropertyTIFFMake: "Apple",
                kCGImagePropertyTIFFModel: "iPhone 16 Pro",
                kCGImagePropertyTIFFSoftware: "iOS 19.0"
            ],
            kCGImagePropertyExifDictionary: [
                kCGImagePropertyExifDateTimeOriginal: "2026:12:25 14:00:00"
            ]
        ]

        CGImageDestinationAddImage(dest, cgImg, props as CFDictionary)
        guard CGImageDestinationFinalize(dest) else {
            fatalError("Failed to write fixture JPEG")
        }
    }

    private func createSamplePDFWithMetadata(at url: URL) throws {
        var mediaBox = CGRect(x: 0, y: 0, width: 612, height: 792)
        let auxInfo: [CFString: Any] = [
            kCGPDFContextAuthor: "Jane Secret",
            kCGPDFContextCreator: "Confidential Editor",
            kCGPDFContextTitle: "Private Contract"
        ]
        guard let ctx = CGContext(url as CFURL, mediaBox: &mediaBox, auxInfo as CFDictionary) else {
            fatalError("Failed to create PDF context")
        }
        ctx.beginPDFPage(nil)
        ctx.setFillColor(CGColor(red: 0.1, green: 0.6, blue: 0.8, alpha: 1))
        ctx.fill(CGRect(x: 72, y: 500, width: 468, height: 180))
        ctx.endPDFPage()
        ctx.closePDF()
    }

    @Test func stripsGPSAndEXIFAndResizesImage() throws {
        let dir = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("dropclean-img-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }

        let inputURL = dir.appendingPathComponent("private-photo.jpg")
        try createSampleImageWithGPS(at: inputURL, width: 1600, height: 1200)

        let before = MetadataInspector.inspectImage(url: inputURL)
        #expect(before.hasGPS == true)
        #expect(before.cameraModel?.contains("iPhone") == true)
        #expect(before.sensitiveTagCount > 0)

        let opts = CompressionOptions(
            imageFormat: .jpeg,
            quality: 0.70,
            stripMetadata: true,
            resizePreset: .max1280,
            destinationMode: .alongside
        )
        let result = FileProcessor.processFile(at: inputURL, options: opts)
        #expect(result.succeeded)
        #expect(result.outputURL?.lastPathComponent == "private-photo-clean.jpg")
        #expect(result.beforeAudit.hasGPS == true)
        #expect(result.afterAudit.hasGPS == false)
        #expect(result.afterAudit.cameraModel == nil)
        #expect(result.afterAudit.sensitiveTagCount == 0)

        // Verify resized dimensions <= 1280px
        let outURL = try #require(result.outputURL)
        let outSource = try #require(CGImageSourceCreateWithURL(outURL as CFURL, nil))
        let outImg = try #require(CGImageSourceCreateImageAtIndex(outSource, 0, nil))
        #expect(max(outImg.width, outImg.height) == 1280)
    }

    @Test func convertsImageToHEICAndPNG() throws {
        let dir = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("dropclean-fmt-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }

        let inputURL = dir.appendingPathComponent("sample.jpg")
        try createSampleImageWithGPS(at: inputURL, width: 400, height: 300)

        let pngResult = FileProcessor.processFile(
            at: inputURL,
            options: CompressionOptions(imageFormat: .png, quality: 0.8, stripMetadata: true)
        )
        #expect(pngResult.succeeded)
        #expect(pngResult.outputURL?.pathExtension.lowercased() == "png")
        #expect(pngResult.afterAudit.hasGPS == false)

        let heicResult = FileProcessor.processFile(
            at: inputURL,
            options: CompressionOptions(imageFormat: .heic, quality: 0.75, stripMetadata: true)
        )
        #expect(heicResult.succeeded)
        #expect(heicResult.outputURL?.pathExtension.lowercased() == "heic")
        #expect(heicResult.afterAudit.hasGPS == false)
    }

    @Test func stripsPDFAuthorAndCompressesPages() throws {
        let dir = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("dropclean-pdf-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }

        let pdfURL = dir.appendingPathComponent("contract.pdf")
        try createSamplePDFWithMetadata(at: pdfURL)

        let before = MetadataInspector.inspectPDF(url: pdfURL)
        #expect(before.author == "Jane Secret")
        #expect(before.sensitiveTagCount >= 2)

        let res = FileProcessor.processFile(
            at: pdfURL,
            options: CompressionOptions(stripMetadata: true, pdfMode: .web150dpi)
        )
        #expect(res.succeeded)
        #expect(res.outputURL?.lastPathComponent == "contract-clean.pdf")
        #expect(res.afterAudit.author == nil)
        #expect(res.afterAudit.sensitiveTagCount < before.sensitiveTagCount)
    }
}
