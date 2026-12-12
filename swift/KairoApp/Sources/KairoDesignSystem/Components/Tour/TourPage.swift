import Foundation

/// Immutable data model describing one slide in Kairo's onboarding show tour.
public struct TourPage: Identifiable {
    public let id: String
    public let imageName: String
    public let fallbackIcon: KairoIcon
    public let prefersAppIconFallback: Bool
    public let title: String
    public let description: String
    public let actions: [TourPageAction]

    public init(
        id: String,
        imageName: String,
        fallbackIcon: KairoIcon = .sparkles,
        prefersAppIconFallback: Bool = false,
        title: String,
        description: String,
        actions: [TourPageAction] = []
    ) {
        self.id = id
        self.imageName = imageName
        self.fallbackIcon = fallbackIcon
        self.prefersAppIconFallback = prefersAppIconFallback
        self.title = title
        self.description = description
        self.actions = actions
    }
}
