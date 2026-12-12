# Showcase Tour Assets

Drop the onboarding tour images into this folder using the exact base filenames below. Until an image is added, the tour renders a themed fallback stage automatically.

## Format & Sizing

- **Supported extensions:** `.png`, `.webp`, `.jpg`, `.jpeg` (checked in that order)
- **Recommended size:** `1200 × 448 px` (`@2x` for the `600 × 224 pt` top artwork stage, `~2.68:1` aspect ratio)
- **Theme variants (optional):** Append `-light` or `-dark` to provide appearance-specific screenshots (for example `tour-record-light.png` and `tour-record-dark.png`). If no theme-specific file exists, Kairo automatically loads the base filename (`tour-record.png`).
- **Framing tip:** Keep key UI details in the upper two-thirds of the image. The bottom ~38% of the artwork container fades smoothly into the window background via an alpha mask.

## Required / Optional Images

| Slide | Base Filename | Required | What to Show |
| --- | --- | --- | --- |
| 1. Welcome to Kairo | `tour-welcome` | Optional | Hero artwork or branded overview of Kairo. Falls back to Kairo's bundled app icon if omitted. |
| 2. Capture Anything | `tour-record` | Recommended | Floating recording toolbar and Full Screen / Window / Area picker with mic & system audio controls. |
| 3. Studio Editor & Motion | `tour-editor` | Recommended | Studio Editor preview showing smooth cursor motion, zoom framing, and canvas/background styling. |
| 4. Timeline & Export | `tour-timeline` | Recommended | Multi-track timeline (clips, zoom blocks, privacy masks, captions) and MP4/GIF export. |
| 5. Support Kairo | `tour-support` | Optional | Community / open-source artwork. Falls back to a themed Kairo support graphic if omitted. |
