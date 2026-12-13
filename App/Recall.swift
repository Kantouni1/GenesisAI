import Foundation

enum RecallIndex {
    static func terms(_ text: String) -> Set<String> {
        var result = Set<String>(), word = "", previous: Character? = nil
        func flush() { if !word.isEmpty { result.insert(word); word = "" } }
        for c in text.lowercased() {
            let chinese = c.unicodeScalars.contains { (0x3400...0x9FFF).contains($0.value) }
            if chinese {
                flush(); result.insert(String(c))
                if let p = previous { result.insert(String(p) + String(c)) }
                previous = c
            } else {
                previous = nil
                if c.isLetter || c.isNumber { word.append(c) } else { flush() }
            }
        }
        flush(); return result
    }
    static func ranked(_ query: String, memories: [Memory], limit: Int = 4) -> [Memory] {
        let q = terms(query); guard !q.isEmpty, limit > 0 else { return [] }
        let docs = memories.map { terms($0.text) }
        var frequency: [String:Int] = [:]
        for doc in docs { for t in doc.intersection(q) { frequency[t,default:0] += 1 } }
        let weighted = q.reduce(0.0) { $0 + weight($1, count: memories.count, df: frequency[$1, default:0]) }
        let scored = memories.indices.compactMap { i -> (Memory, Double)? in
            let matches = docs[i].intersection(q)
            guard !matches.isEmpty else {return nil}
            let score = matches.reduce(0.0) { $0 + weight($1,count:memories.count,df:frequency[$1,default:0]) } / max(1,weighted)
            return (memories[i],score)
        }
        return scored.sorted { a,b in a.1 == b.1 ? a.0.date > b.0.date : a.1 > b.1 }.prefix(limit).map {$0.0}
    }
    static func bestExcerpt(_ text: String, for query: String, limit: Int = 160) -> String {
        guard limit > 0 else {return ""}
        let chars=Array(text.prefix(2400))
        guard chars.count > limit else {return String(chars)}
        let q=terms(query)
        guard !q.isEmpty else {return String(chars.prefix(limit))}
        var best=String(chars.prefix(limit))
        var score = -1.0
        let strideSize=max(1,limit/2)
        for start in stride(from:0,to:chars.count,by:strideSize) {
            let candidate=String(chars[start..<min(start+limit,chars.count)])
            let overlap=terms(candidate).intersection(q)
            let value=overlap.reduce(0.0){$0 + ($1.count>1 ? 3.0:1.0)}
            if value>score {score=value;best=candidate}
        }
        return best
    }
    private static func weight(_ term: String, count: Int, df: Int) -> Double {
        (term.count > 1 ? 3.0 : 1.0) * (1 + log(Double(count+1)/Double(df+1)))
    }
}
struct StudyReview: Codable, Equatable {
    var itemID: UUID
    var text: String
    var date = Date()
}
