import Foundation

extension Growth {
    static func studySource(_ id: UUID) -> String { "学习·用户批准：" + id.uuidString }
    mutating func approveStudy(_ id: UUID) -> Bool {
        guard let i = life.queue.firstIndex(where: {$0.id == id}),
              let summary = life.queue[i].summary, !summary.isEmpty,
              life.queue[i].approved != true,
              life.reviewLog.contains(where: {$0.itemID == id}) else {return false}
        let item = life.queue[i]
        life.queue[i].approved = true
        remember("\(item.title)\n来源：\(item.source)\n原文摘录：\(String(item.material.prefix(600)))\n摘要（用户批准收录，不代表事实已验证）：\(summary)", source: Self.studySource(id))
        journal.append("用户批准收录：\(item.title)")
        if journal.count > 200 {journal.removeFirst(journal.count-200)}
        return true
    }
    mutating func revokeStudy(_ id: UUID) {
        if let i = life.queue.firstIndex(where: {$0.id == id}) {life.queue[i].approved = false}
        memories.removeAll {$0.source == Self.studySource(id)}
    }
    mutating func deleteStudy(_ id: UUID) {
        revokeStudy(id)
        life.queue.removeAll {$0.id == id}
        life.reviews = life.reviewLog.filter {$0.itemID != id}
    }
    mutating func deleteMemory(_ id: UUID) {
        if let memory = memories.first(where: {$0.id == id}),
           let item = life.queue.first(where: { Self.studySource($0.id) == memory.source }) {revokeStudy(item.id)}
        memories.removeAll {$0.id == id}
    }
}
