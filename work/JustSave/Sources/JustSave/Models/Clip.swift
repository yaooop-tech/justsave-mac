import Foundation
import Observation
import MediaCore

@Observable @MainActor
final class Clip: Identifiable {
    enum Phase: Equatable {
        case awaitingConfirmation, queued, inspecting, ready, failed(String)
    }

    let id = UUID()
    let source: URL
    var phase: Phase
    var media: Media?
    var quality: Quality?
    var compact = false
    var job: Download?
    var inspection: Task<Void,Never>?
    var displayName: String { media?.title ?? source.host ?? source.absoluteString }
    var canStart: Bool { phase == .ready && quality != nil && job == nil }
    var isPending: Bool { phase == .queued || phase == .inspecting }

    init(_ source: URL, inspect: Bool) {
        self.source = source
        phase = inspect ? .queued : .awaitingConfirmation
    }
}
