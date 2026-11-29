import Foundation
import Observation
import KairoKit

/// Observable state and KairoCore actions backing the floating bottom recording toolbar.
@Observable
@MainActor
public final class RecordingToolbarModel {
    public var sourceMode: CaptureSourceMode = .fullScreen
    public var isMicEnabled = false
    public var isSystemAudioEnabled = true
    public var isRecording = false
    public var statusMessage: String?

    private var recorder: RecorderHandle?
    private let onClose: () -> Void

    public init(onClose: @escaping () -> Void) {
        self.onClose = onClose
    }

    public func toggleRecording() {
        if isRecording {
            stopRecording()
        } else {
            startRecording()
        }
    }

    public func closeToolbar() {
        if isRecording {
            recorder?.cancel()
            recorder = nil
            isRecording = false
        }
        onClose()
    }

    private func startRecording() {
        statusMessage = nil

        let target: RecordTargetDto = switch sourceMode {
        case .fullScreen:
            .display(id: 0)
        case .window:
            if let firstWindow = KairoClient.devices().windows.first {
                .window(id: firstWindow.id)
            } else {
                .display(id: 0)
            }
        case .area:
            .area(displayId: 0, x: 200, y: 150, width: 1280, height: 720)
        }

        let options = RecordOptionsDto(
            target: target,
            systemAudio: isSystemAudioEnabled,
            micEnabled: isMicEnabled,
            micId: nil,
            cameraEnabled: false,
            cameraId: nil,
            cameraStyleJson: nil,
            fps: KairoClient.isLightMode ? 30 : 60,
            recordKeys: true,
            outputDir: nil,
            projectName: nil,
            hideDesktopIcons: false,
            hideDock: false
        )

        do {
            recorder = try RecorderHandle.start(options: options)
            isRecording = true
        } catch {
            statusMessage = error.localizedDescription
        }
    }

    private func stopRecording() {
        guard let activeRecorder = recorder else {
            isRecording = false
            return
        }
        recorder = nil
        isRecording = false

        do {
            _ = try activeRecorder.stop()
        } catch {
            statusMessage = error.localizedDescription
        }
    }
}
