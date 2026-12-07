import AppKit
import Foundation
import KubaiIcons
import SwiftUI

private struct BakeOptions {
    let sourcePath: String
    let outputDir: String
    let baseSize: CGFloat = 24
    let strokeWidth: Double = 1.75
    let renderScale: CGFloat = 4.0 // 24pt * 4 = 96x96 px crisp Retina template PNG
}

private enum BakeError: LocalizedError {
    case usage(String)
    case unreadableSource(String)
    case noIconsFound(String)
    case unknownKubaiIcons([String])
    case renderFailed(String, String)

    var errorDescription: String? {
        switch self {
        case .usage(let msg):
            return "\(msg)\nUsage: icon-bake --source <KairoIcon.swift> --output <Resources/Icons>"
        case .unreadableSource(let path):
            return "Could not read KairoIcon source file at: \(path)"
        case .noIconsFound(let path):
            return "No `case` declarations found inside `enum KairoIcon` in: \(path)"
        case .unknownKubaiIcons(let names):
            return "Unknown Kubai Line icon name(s): \(names.joined(separator: ", "))"
        case .renderFailed(let name, let variant):
            return "Failed to render PNG for icon '\(name)' (variant '\(variant)')"
        }
    }
}

private func parseArgs() throws -> BakeOptions {
    let args = Array(CommandLine.arguments.dropFirst())
    var sourcePath: String?
    var outputDir: String?
    var index = 0
    while index < args.count {
        switch args[index] {
        case "--source":
            index += 1
            guard index < args.count else { throw BakeError.usage("Missing value for --source") }
            sourcePath = args[index]
        case "--output":
            index += 1
            guard index < args.count else { throw BakeError.usage("Missing value for --output") }
            outputDir = args[index]
        default:
            throw BakeError.usage("Unknown argument: \(args[index])")
        }
        index += 1
    }
    guard let sourcePath, let outputDir else {
        throw BakeError.usage("Both --source and --output are required.")
    }
    return BakeOptions(sourcePath: sourcePath, outputDir: outputDir)
}

/// Parses `case foo = "foo-bar"` and `case foo` declarations inside `enum KairoIcon`.
private func parseIconRawValues(from sourcePath: String) throws -> [String] {
    guard let contents = try? String(contentsOfFile: sourcePath, encoding: .utf8) else {
        throw BakeError.unreadableSource(sourcePath)
    }

    let pattern = #"^\s*case\s+(`?[A-Za-z_][A-Za-z0-9_]*`?)(?:\s*=\s*"([^"]+)")?"#
    let regex = try NSRegularExpression(pattern: pattern, options: [])

    var insideEnum = false
    var results: [String] = []
    var seen = Set<String>()

    for line in contents.components(separatedBy: .newlines) {
        if !insideEnum {
            if line.contains("enum KairoIcon") {
                insideEnum = true
            }
            continue
        }
        if line.trimmingCharacters(in: .whitespaces) == "}" {
            break
        }
        let range = NSRange(line.startIndex..., in: line)
        if let match = regex.firstMatch(in: line, options: [], range: range),
           let identRange = Range(match.range(at: 1), in: line)
        {
            let ident = line[identRange].trimmingCharacters(in: CharacterSet(charactersIn: "`"))
            let rawValue: String
            if match.range(at: 2).location != NSNotFound,
               let rawRange = Range(match.range(at: 2), in: line)
            {
                rawValue = String(line[rawRange])
            } else {
                rawValue = ident
            }
            if seen.insert(rawValue).inserted {
                results.append(rawValue)
            }
        }
    }

    guard !results.isEmpty else {
        throw BakeError.noIconsFound(sourcePath)
    }
    return results
}

@MainActor
private func renderTemplatePNG(
    for icon: KubaiLineName,
    variant: KubaiLineVariant,
    options: BakeOptions
) throws -> Data {
    let cgImage: CGImage?
    switch variant {
    case .outline, .fill:
        let renderer = ImageRenderer(
            content: KubaiLineIcon(
                icon,
                progress: 0,
                size: options.baseSize,
                strokeWidth: options.strokeWidth,
                variant: variant,
                color: .black
            )
        )
        renderer.scale = options.renderScale
        cgImage = renderer.cgImage
    case .lineDuo, .solidTint:
        let renderer = ImageRenderer(
            content: KubaiLineIcon(
                icon,
                progress: 0,
                size: options.baseSize,
                strokeWidth: options.strokeWidth,
                variant: variant,
                color: .white,
                background: .black
            )
            .luminanceToAlpha()
        )
        renderer.scale = options.renderScale
        cgImage = renderer.cgImage
    }

    guard let cgImage else {
        throw BakeError.renderFailed(icon.rawValue, variant.rawValue)
    }
    let rep = NSBitmapImageRep(cgImage: cgImage)
    guard let pngData = rep.representation(using: .png, properties: [:]) else {
        throw BakeError.renderFailed(icon.rawValue, variant.rawValue)
    }
    return pngData
}

@MainActor
private func run() throws {
    _ = NSApplication.shared

    let options = try parseArgs()
    let rawValues = try parseIconRawValues(from: options.sourcePath)

    var resolved: [KubaiLineName] = []
    var missing: [String] = []
    for raw in rawValues {
        if let name = KubaiLineName(rawValue: raw) {
            resolved.append(name)
        } else {
            missing.append(raw)
        }
    }
    if !missing.isEmpty {
        throw BakeError.unknownKubaiIcons(missing)
    }

    let fm = FileManager.default
    let outputRoot = URL(fileURLWithPath: options.outputDir, isDirectory: true)
    try fm.createDirectory(at: outputRoot, withIntermediateDirectories: true)

    var written = 0
    var unchanged = 0
    var removed = 0
    let expectedFiles = Set(resolved.map { "\($0.rawValue).png" })

    for variant in KubaiLineVariant.allCases {
        let variantDir = outputRoot.appendingPathComponent(variant.rawValue, isDirectory: true)
        try fm.createDirectory(at: variantDir, withIntermediateDirectories: true)

        for icon in resolved {
            let pngData = try renderTemplatePNG(for: icon, variant: variant, options: options)
            let targetURL = variantDir.appendingPathComponent("\(icon.rawValue).png")
            if let existing = try? Data(contentsOf: targetURL), existing == pngData {
                unchanged += 1
            } else {
                try pngData.write(to: targetURL, options: .atomic)
                written += 1
            }
        }

        if let existingEntries = try? fm.contentsOfDirectory(atPath: variantDir.path) {
            for entry in existingEntries where entry.hasSuffix(".png") && !expectedFiles.contains(entry) {
                try fm.removeItem(at: variantDir.appendingPathComponent(entry))
                removed += 1
            }
        }
    }

    let total = resolved.count * KubaiLineVariant.allCases.count
    print(
        "Baked \(resolved.count) icons x \(KubaiLineVariant.allCases.count) variants (\(total) PNGs: \(written) written, \(unchanged) unchanged, \(removed) removed) -> \(options.outputDir)"
    )
}

do {
    try MainActor.assumeIsolated {
        try run()
    }
} catch {
    fputs("error: \(error.localizedDescription)\n", stderr)
    exit(1)
}
