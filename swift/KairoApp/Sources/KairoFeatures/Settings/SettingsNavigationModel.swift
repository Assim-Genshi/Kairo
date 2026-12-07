import Foundation
import Observation

/// Observable navigation state tracking the currently active Settings tab.
@Observable
@MainActor
public final class SettingsNavigationModel {
    public var selectedTab: SettingsTab

    public init(selectedTab: SettingsTab = .appearance) {
        self.selectedTab = selectedTab
    }
}
