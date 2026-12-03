import Foundation

/// Lifecycle phase shared across the recording toolbar so idle, pre-recording countdown,
/// startup, live recording, and paused states stay synchronized from a single source of truth.
public enum RecordingToolbarPhase: Equatable, Hashable, Sendable {
    /// Ready to configure capture mode, target, and audio sources.
    case idle
    /// Pre-recording countdown (`secondsRemaining`: e.g. 3, 2, 1) before capture begins.
    case countdown(secondsRemaining: Int)
    /// Capture pipeline is booting up (`RecorderHandle.start`); indicator stays steady.
    case starting
    /// Actively recording with live elapsed seconds (excluding pauses).
    case recording(elapsedSeconds: Double)
    /// Recording is paused with the elapsed clock frozen at `elapsedSeconds`.
    case paused(elapsedSeconds: Double)

    public var isIdle: Bool {
        if case .idle = self { return true }
        return false
    }

    public var isCountdown: Bool {
        if case .countdown = self { return true }
        return false
    }

    public var isStarting: Bool {
        if case .starting = self { return true }
        return false
    }

    public var isRecording: Bool {
        if case .recording = self { return true }
        return false
    }

    public var isPaused: Bool {
        if case .paused = self { return true }
        return false
    }

    /// True while an active capture session exists (either recording or paused).
    public var isSessionActive: Bool {
        switch self {
        case .recording, .paused: true
        case .idle, .countdown, .starting: false
        }
    }

    /// True whenever the toolbar should display its compact recording layout (timer + pause + cancel/stop).
    public var showsRecordingControls: Bool {
        switch self {
        case .idle: false
        case .countdown, .starting, .recording, .paused: true
        }
    }

    /// True once a live capture session can be paused or resumed.
    public var canTogglePause: Bool {
        isSessionActive
    }

    /// True only while actively capturing, ensuring the recording dot stays steady before start and stops blinking when paused.
    public var isIndicatorBlinking: Bool {
        if case .recording = self { return true }
        return false
    }

    public var elapsedSeconds: Double {
        switch self {
        case .recording(let seconds), .paused(let seconds):
            return seconds
        case .idle, .countdown, .starting:
            return 0
        }
    }

    public var countdownSeconds: Int? {
        if case .countdown(let seconds) = self { return seconds }
        return nil
    }
}
