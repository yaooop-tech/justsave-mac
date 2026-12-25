import Foundation
import MediaCore
import SwiftUI

@MainActor @Observable
final class Download: Identifiable {
    let id = UUID()
    let title: String
    let label: String
    var file: URL?
    var failure: String?
    var transfer: Transfer = .downloading(nil,"")
    var task: Task<Void,Never>?
    init(title: String, label: String, file: URL? = nil) {
        self.title = title
        self.label = label
        self.file = file
    }
    var active: Bool { file == nil && failure == nil }
    var fraction: Double? {
        switch transfer {
        case .downloading(let value,_), .encoding(let value): value
        case .validating: nil
        }
    }
    var status: String {
        if let failure { return failure }
        if let file { return file.fileSizeText ?? "已保存" }
        let number = fraction.map { "  \(Int($0*100))%" } ?? ""
        switch transfer {
        case .downloading(_,let speed):
            let suffix = speed.isEmpty || speed.contains("Unknown") || speed == "NA" ? "" : "  ·  " + speed
            return "正在下载" + number + suffix
        case .encoding: return "正在压缩" + number
        case .validating: return "正在检查视频"
        }
    }
}
extension URL {
    var fileSizeText: String? {
        guard let count = try? resourceValues(forKeys:[.fileSizeKey]).fileSize else { return nil }
        return ByteCountFormatter.string(fromByteCount:Int64(count),countStyle:.file)
    }
}
