import Foundation

/// Persisted capture toolbar preferences restored across app launches.
public struct CapturePreferences: Equatable, Codable, Sendable {
    public var sourceMode: CaptureSourceMode
    public var selectedDisplayID: UInt32?
    public var selectedWindow: PickedWindow?
    public var selectedArea: AreaSelection?
    public var isMicEnabled: Bool
    public var isSystemAudioEnabled: Bool

    public init(
        sourceMode: CaptureSourceMode = .fullScreen,
        selectedDisplayID: UInt32? = nil,
        selectedWindow: PickedWindow? = nil,
        selectedArea: AreaSelection? = nil,
        isMicEnabled: Bool = false,
        isSystemAudioEnabled: Bool = true
    ) {
        self.sourceMode = sourceMode
        self.selectedDisplayID = selectedDisplayID
        self.selectedWindow = selectedWindow
        self.selectedArea = selectedArea
        self.isMicEnabled = isMicEnabled
        self.isSystemAudioEnabled = isSystemAudioEnabled
    }
}
