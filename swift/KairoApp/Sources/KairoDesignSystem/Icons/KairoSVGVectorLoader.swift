import AppKit
import CoreGraphics
import Foundation

/// Lightweight CoreGraphics SVG vector loader for monochrome brand assets (e.g. `kairo-logo.svg`).
/// Parses `viewBox`, nested `<g>`/`<path>` transforms, `fill-rule`, and standard SVG path commands
/// into resolution-independent vector `NSImage`s.
enum KairoSVGVectorLoader {
    struct ParsedShape {
        let path: CGPath
        let fillRule: CGPathFillRule
    }

    struct ParsedDocument {
        let viewBox: CGRect
        let shapes: [ParsedShape]
    }

    static func templateImage(from url: URL, size: NSSize) -> NSImage? {
        guard let data = try? Data(contentsOf: url),
              let document = parse(data: data)
        else {
            return nil
        }
        return makeTemplateImage(from: document, size: size)
    }

    static func parse(data: Data) -> ParsedDocument? {
        let delegate = SVGXMLDelegate()
        let parser = XMLParser(data: data)
        parser.delegate = delegate
        guard parser.parse(), !delegate.shapes.isEmpty else {
            return nil
        }

        let viewBox: CGRect
        if let parsedViewBox = delegate.viewBox,
           parsedViewBox.width > 0,
           parsedViewBox.height > 0
        {
            viewBox = parsedViewBox
        } else {
            let union = delegate.shapes.reduce(CGRect.null) { partial, shape in
                partial.union(shape.path.boundingBoxOfPath)
            }
            guard !union.isNull, union.width > 0, union.height > 0 else {
                return nil
            }
            viewBox = union
        }

        return ParsedDocument(viewBox: viewBox, shapes: delegate.shapes)
    }

    static func makeTemplateImage(from document: ParsedDocument, size: NSSize) -> NSImage {
        let image = NSImage(size: size, flipped: true) { rect in
            guard let context = NSGraphicsContext.current?.cgContext else {
                return false
            }

            let viewBox = document.viewBox
            let scale = min(rect.width / viewBox.width, rect.height / viewBox.height)
            let offsetX = rect.minX + (rect.width - viewBox.width * scale) / 2 - viewBox.minX * scale
            let offsetY = rect.minY + (rect.height - viewBox.height * scale) / 2 - viewBox.minY * scale

            context.saveGState()
            context.setAllowsAntialiasing(true)
            context.setShouldAntialias(true)
            context.translateBy(x: offsetX, y: offsetY)
            context.scaleBy(x: scale, y: scale)
            context.setFillColor(NSColor.black.cgColor)

            for shape in document.shapes {
                context.addPath(shape.path)
                context.fillPath(using: shape.fillRule)
            }

            context.restoreGState()
            return true
        }
        image.isTemplate = true
        return image
    }
}

private final class SVGXMLDelegate: NSObject, XMLParserDelegate {
    var viewBox: CGRect?
    var shapes: [KairoSVGVectorLoader.ParsedShape] = []

    private var transformStack: [CGAffineTransform] = [.identity]
    private var fillRuleStack: [CGPathFillRule] = [.winding]

    func parser(
        _ parser: XMLParser,
        didStartElement elementName: String,
        namespaceURI: String?,
        qualifiedName qName: String?,
        attributes attributeDict: [String: String]
    ) {
        let name = elementName.lowercased()
        let parentTransform = transformStack.last ?? .identity
        let localTransform = attributeDict["transform"].map(Self.parseTransformList) ?? .identity
        let currentTransform = localTransform.concatenating(parentTransform)
        transformStack.append(currentTransform)

        let parentFillRule = fillRuleStack.last ?? .winding
        let currentFillRule = Self.parseFillRule(from: attributeDict) ?? parentFillRule
        fillRuleStack.append(currentFillRule)

        if name == "svg", let rawViewBox = attributeDict["viewBox"] ?? attributeDict["viewbox"] {
            viewBox = Self.parseViewBox(rawViewBox)
        } else if name == "path", let d = attributeDict["d"] {
            if let rawPath = SVGPathParser.parse(d) {
                var transform = currentTransform
                if let transformed = rawPath.copy(using: &transform) {
                    shapes.append(.init(path: transformed, fillRule: currentFillRule))
                }
            }
        }
    }

    func parser(
        _ parser: XMLParser,
        didEndElement elementName: String,
        namespaceURI: String?,
        qualifiedName qName: String?
    ) {
        if transformStack.count > 1 {
            transformStack.removeLast()
        }
        if fillRuleStack.count > 1 {
            fillRuleStack.removeLast()
        }
    }

    private static func parseViewBox(_ raw: String) -> CGRect? {
        let numbers = parseNumbers(raw)
        guard numbers.count == 4 else { return nil }
        return CGRect(x: numbers[0], y: numbers[1], width: numbers[2], height: numbers[3])
    }

    private static func parseFillRule(from attributes: [String: String]) -> CGPathFillRule? {
        if let direct = attributes["fill-rule"]?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() {
            if direct == "evenodd" { return .evenOdd }
            if direct == "nonzero" { return .winding }
        }
        if let style = attributes["style"] {
            for declaration in style.split(separator: ";") {
                let parts = declaration.split(separator: ":", maxSplits: 1)
                guard parts.count == 2 else { continue }
                let key = parts[0].trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
                let value = parts[1].trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
                if key == "fill-rule" {
                    if value == "evenodd" { return .evenOdd }
                    if value == "nonzero" { return .winding }
                }
            }
        }
        return nil
    }

    private static func parseTransformList(_ raw: String) -> CGAffineTransform {
        var result = CGAffineTransform.identity
        let nsRaw = raw as NSString
        guard let regex = try? NSRegularExpression(pattern: "([a-zA-Z]+)\\s*\\(([^)]*)\\)") else {
            return result
        }
        let matches = regex.matches(in: raw, range: NSRange(location: 0, length: nsRaw.length))
        for match in matches {
            guard match.numberOfRanges == 3 else { continue }
            let fn = nsRaw.substring(with: match.range(at: 1)).lowercased()
            let args = parseNumbers(nsRaw.substring(with: match.range(at: 2)))
            let step: CGAffineTransform
            switch fn {
            case "matrix" where args.count == 6:
                step = CGAffineTransform(
                    a: args[0],
                    b: args[1],
                    c: args[2],
                    d: args[3],
                    tx: args[4],
                    ty: args[5]
                )
            case "translate" where args.count >= 1:
                step = CGAffineTransform(
                    translationX: args[0],
                    y: args.count >= 2 ? args[1] : 0
                )
            case "scale" where args.count >= 1:
                step = CGAffineTransform(
                    scaleX: args[0],
                    y: args.count >= 2 ? args[1] : args[0]
                )
            case "rotate" where args.count >= 1:
                let radians = args[0] * .pi / 180.0
                if args.count >= 3 {
                    let cx = args[1]
                    let cy = args[2]
                    step = CGAffineTransform(translationX: -cx, y: -cy)
                        .concatenating(CGAffineTransform(rotationAngle: radians))
                        .concatenating(CGAffineTransform(translationX: cx, y: cy))
                } else {
                    step = CGAffineTransform(rotationAngle: radians)
                }
            default:
                step = .identity
            }
            // In SVG transform lists ("T1 T2"), T2 applies to geometry before T1.
            result = step.concatenating(result)
        }
        return result
    }

    private static func parseNumbers(_ raw: String) -> [CGFloat] {
        var scanner = SVGNumberScanner(raw)
        var values: [CGFloat] = []
        while let value = scanner.nextNumber() {
            values.append(value)
        }
        return values
    }
}

private enum SVGPathParser {
    static func parse(_ d: String) -> CGPath? {
        let path = CGMutablePath()
        var scanner = SVGNumberScanner(d)

        var current = CGPoint.zero
        var subpathStart = CGPoint.zero
        var lastCubicControl: CGPoint?
        var lastQuadControl: CGPoint?
        var activeCommand: Character?

        while true {
            scanner.skipSeparators()
            if scanner.isAtEnd { break }

            if let cmd = scanner.peekCommand() {
                scanner.advance()
                activeCommand = cmd
            }

            guard let command = activeCommand else { break }

            switch command {
            case "M", "m":
                guard let x = scanner.nextNumber(), let y = scanner.nextNumber() else { return path }
                let point = command == "m"
                    ? CGPoint(x: current.x + x, y: current.y + y)
                    : CGPoint(x: x, y: y)
                path.move(to: point)
                current = point
                subpathStart = point
                lastCubicControl = nil
                lastQuadControl = nil
                // Subsequent coordinate pairs after M/m are treated as implicit L/l.
                activeCommand = command == "m" ? "l" : "L"

            case "L", "l":
                guard let x = scanner.nextNumber(), let y = scanner.nextNumber() else { return path }
                let point = command == "l"
                    ? CGPoint(x: current.x + x, y: current.y + y)
                    : CGPoint(x: x, y: y)
                path.addLine(to: point)
                current = point
                lastCubicControl = nil
                lastQuadControl = nil

            case "H", "h":
                guard let x = scanner.nextNumber() else { return path }
                let point = CGPoint(x: command == "h" ? current.x + x : x, y: current.y)
                path.addLine(to: point)
                current = point
                lastCubicControl = nil
                lastQuadControl = nil

            case "V", "v":
                guard let y = scanner.nextNumber() else { return path }
                let point = CGPoint(x: current.x, y: command == "v" ? current.y + y : y)
                path.addLine(to: point)
                current = point
                lastCubicControl = nil
                lastQuadControl = nil

            case "C", "c":
                guard let x1 = scanner.nextNumber(),
                      let y1 = scanner.nextNumber(),
                      let x2 = scanner.nextNumber(),
                      let y2 = scanner.nextNumber(),
                      let x = scanner.nextNumber(),
                      let y = scanner.nextNumber()
                else { return path }
                let isRel = command == "c"
                let cp1 = isRel ? CGPoint(x: current.x + x1, y: current.y + y1) : CGPoint(x: x1, y: y1)
                let cp2 = isRel ? CGPoint(x: current.x + x2, y: current.y + y2) : CGPoint(x: x2, y: y2)
                let end = isRel ? CGPoint(x: current.x + x, y: current.y + y) : CGPoint(x: x, y: y)
                path.addCurve(to: end, control1: cp1, control2: cp2)
                current = end
                lastCubicControl = cp2
                lastQuadControl = nil

            case "S", "s":
                guard let x2 = scanner.nextNumber(),
                      let y2 = scanner.nextNumber(),
                      let x = scanner.nextNumber(),
                      let y = scanner.nextNumber()
                else { return path }
                let isRel = command == "s"
                let cp1: CGPoint
                if let previous = lastCubicControl {
                    cp1 = CGPoint(x: 2 * current.x - previous.x, y: 2 * current.y - previous.y)
                } else {
                    cp1 = current
                }
                let cp2 = isRel ? CGPoint(x: current.x + x2, y: current.y + y2) : CGPoint(x: x2, y: y2)
                let end = isRel ? CGPoint(x: current.x + x, y: current.y + y) : CGPoint(x: x, y: y)
                path.addCurve(to: end, control1: cp1, control2: cp2)
                current = end
                lastCubicControl = cp2
                lastQuadControl = nil

            case "Q", "q":
                guard let x1 = scanner.nextNumber(),
                      let y1 = scanner.nextNumber(),
                      let x = scanner.nextNumber(),
                      let y = scanner.nextNumber()
                else { return path }
                let isRel = command == "q"
                let cp = isRel ? CGPoint(x: current.x + x1, y: current.y + y1) : CGPoint(x: x1, y: y1)
                let end = isRel ? CGPoint(x: current.x + x, y: current.y + y) : CGPoint(x: x, y: y)
                path.addQuadCurve(to: end, control: cp)
                current = end
                lastQuadControl = cp
                lastCubicControl = nil

            case "T", "t":
                guard let x = scanner.nextNumber(), let y = scanner.nextNumber() else { return path }
                let isRel = command == "t"
                let cp: CGPoint
                if let previous = lastQuadControl {
                    cp = CGPoint(x: 2 * current.x - previous.x, y: 2 * current.y - previous.y)
                } else {
                    cp = current
                }
                let end = isRel ? CGPoint(x: current.x + x, y: current.y + y) : CGPoint(x: x, y: y)
                path.addQuadCurve(to: end, control: cp)
                current = end
                lastQuadControl = cp
                lastCubicControl = nil

            case "Z", "z":
                path.closeSubpath()
                current = subpathStart
                lastCubicControl = nil
                lastQuadControl = nil
                activeCommand = nil

            default:
                return nil
            }
        }

        return path.isEmpty ? nil : path
    }
}

private struct SVGNumberScanner {
    private let scalars: [UnicodeScalar]
    private var index: Int = 0

    init(_ string: String) {
        self.scalars = Array(string.unicodeScalars)
    }

    var isAtEnd: Bool { index >= scalars.count }

    mutating func advance() {
        if index < scalars.count {
            index += 1
        }
    }

    mutating func skipSeparators() {
        while index < scalars.count {
            let s = scalars[index]
            if s == " " || s == "\t" || s == "\n" || s == "\r" || s == "," {
                index += 1
            } else {
                break
            }
        }
    }

    func peekCommand() -> Character? {
        guard index < scalars.count else { return nil }
        let s = scalars[index]
        if (s >= "A" && s <= "Z") || (s >= "a" && s <= "z") {
            return Character(s)
        }
        return nil
    }

    mutating func nextNumber() -> CGFloat? {
        skipSeparators()
        guard index < scalars.count else { return nil }

        let start = index
        if scalars[index] == "+" || scalars[index] == "-" {
            index += 1
        }

        var hasDigits = false
        while index < scalars.count, scalars[index] >= "0", scalars[index] <= "9" {
            hasDigits = true
            index += 1
        }

        if index < scalars.count, scalars[index] == "." {
            index += 1
            while index < scalars.count, scalars[index] >= "0", scalars[index] <= "9" {
                hasDigits = true
                index += 1
            }
        }

        guard hasDigits else {
            index = start
            return nil
        }

        if index < scalars.count, scalars[index] == "e" || scalars[index] == "E" {
            let expStart = index
            index += 1
            if index < scalars.count, scalars[index] == "+" || scalars[index] == "-" {
                index += 1
            }
            var hasExpDigits = false
            while index < scalars.count, scalars[index] >= "0", scalars[index] <= "9" {
                hasExpDigits = true
                index += 1
            }
            if !hasExpDigits {
                index = expStart
            }
        }

        let token = String(String.UnicodeScalarView(scalars[start..<index]))
        guard let value = Double(token) else {
            index = start
            return nil
        }
        return CGFloat(value)
    }
}
