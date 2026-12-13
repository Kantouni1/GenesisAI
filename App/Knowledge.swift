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


extension Growth {
    func relatedStudyItems(to item: StudyItem, limit: Int = 5) -> [StudyItem] {
        let q=RecallIndex.terms(item.title+" "+item.material)
        let ranked=life.queue.filter{$0.approved == true && $0.id != item.id}.compactMap {other -> (StudyItem,Int)? in
            let overlap=q.intersection(RecallIndex.terms(other.title+" "+other.material)).filter{$0.count>1}
            guard overlap.count>=2 else {return nil}
            return (other,overlap.count)
        }.sorted{a,b in a.1==b.1 ? a.0.created>b.0.created : a.1>b.1}
        return ranked.prefix(max(0,limit)).map{$0.0}
    }
    func comparisonSources(for query: String) -> [StudyItem] {
        var selected:[StudyItem]=[]
        var sources=Set<String>()
        let q=RecallIndex.terms(query)
        guard !q.isEmpty else {return []}
        let items=life.queue.filter{$0.approved==true}.map {item in
            (item, q.intersection(RecallIndex.terms(item.title+" "+item.material)).reduce(0){$0+($1.count>1 ? 3:1)})
        }.filter{$0.1>0}.sorted{$0.1>$1.1}
        for (item,_) in items {
            let source=item.source.components(separatedBy:" · ").first ?? item.source
            if sources.insert(source).inserted {selected.append(item)}
            if selected.count==3 {break}
        }
        return selected
    }
}
