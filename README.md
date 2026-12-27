# DropClean — by [DigiRevLabs](https://digirevlabs.com)

> **Part of the [DigiRevLabs](https://digirevlabs.com) Open-Source Suite** — Explore more native apps, browser tools, and retro games at **[digirevlabs.com](https://digirevlabs.com)**.

Never upload private photos, receipts, or PDFs to sketchy web converters again. DropClean is a 100% offline macOS menu-bar & drag-and-drop file compressor, format converter, and EXIF/GPS metadata scrubber powered by Apple's native `ImageIO` and `PDFKit`.

## Features
- **Instant Drag-and-Drop Compression:** Drop HEIC, PNG, JPG, WebP, TIFF, or PDF files onto DropClean to shrink and convert locally in milliseconds
- **GPS & EXIF Privacy Scrubber:** Strips GPS coordinates, camera make/model, timestamps, IPTC/XMP, and PDF Author/Creator metadata while baking visual orientation so portrait photos never rotate sideways
- **Before/After Privacy Audit:** Verifies every output file with `ImageIO` / `PDFKit` and displays exact size savings (`-68%`) and `GPS SCRUBBED` badges
- **Flexible Presets:** Convert to JPG, PNG, HEIC, or TIFF; adjust quality (40%–95%); cap max width (`2560px` / `1920px` / `1280px`); compress PDFs (`150 DPI` / `200 DPI` / `Strip Meta Only`)
- **Zero Uploads, Zero Telemetry, MIT Open Source**

## Compatibility
- **macOS 13.0 Ventura or later** — Universal Binary (**Apple Silicon & Intel Macs**)

## Build & Run
```bash
git clone https://github.com/DigiRevLabs/dropclean-macos.git
cd dropclean-macos
swift test
bash scripts/bundle-app.sh 0.1.1
open dist/DropClean.app
```

> **Gatekeeper note for unsigned GitHub builds:** After moving `DropClean.app` into `/Applications`, run `xattr -cr /Applications/DropClean.app` once.

## License
MIT License — Copyright (c) 2026 [DigiRevLabs](https://digirevlabs.com).
