import Foundation

struct Affect: Codable, Equatable {
    var valence = 50
    var energy = 65
    var curiosity = 60
    var tensionValue: Int? = nil
    var tension: Int { get { tensionValue ?? 20 } set { tensionValue = Self.bound(newValue) } }
    var label: String { energy < 25 ? "疲倦（模拟）" : tension > 65 ? "紧张（模拟）" : valence < 35 ? "低落（模拟）" : valence > 70 ? "愉快（模拟）" : curiosity > 75 ? "好奇（模拟）" : "平静（模拟）" }
    mutating func feedback(_ positive: Bool) {
        valence = Self.bound(valence + (positive ? 8 : -8))
        energy = Self.bound(energy + (positive ? 2 : -2))
        tension += positive ? -4 : 6
    }
    mutating func studied() { energy = Self.bound(energy - 3); curiosity = Self.bound(curiosity + 2) }
    mutating func rest() { energy = Self.bound(energy + 15); valence += (50-valence)/4; tension -= 12 }
    static func bound(_ n: Int) -> Int { min(100,max(0,n)) }
}
struct StudyItem: Codable, Identifiable, Equatable {
    var id = UUID()
    var title: String
    var material: String
    var source: String
    var summary: String? = nil
    var approved: Bool? = nil
    var created = Date()
    var nextReview: Date? = nil
    var reviewStage: Int? = nil
}
struct LearningState: Codable, Equatable {
    var reviews: [StudyReview]? = nil
    var reviewLog: [StudyReview] { reviews ?? [] }
    var affect = Affect()
    var queue: [StudyItem] = []
    var sessions = 0
    var foregroundAuto = false
    var plannedTopics: [String]? = nil
    var failedTopicsData: [String]? = nil
    var failedTopics: [String] { failedTopicsData ?? [] }
    mutating func recordFailedTopic(_ topic: String) {
        let clean=String(topic.trimmingCharacters(in:.whitespacesAndNewlines).prefix(60))
        guard !clean.isEmpty,!clean.contains("://"),!clean.contains("@") else {return}
        failedTopicsData=Array((failedTopics.filter{$0 != clean}+[clean]).suffix(20))
    }
    mutating func retryFailedTopic(_ topic: String) -> Bool {
        guard failedTopics.contains(topic),planTopic(topic) else {return false}
        failedTopicsData=failedTopics.filter{$0 != topic};return true
    }
    mutating func clearFailedTopic(_ topic: String) {failedTopicsData=failedTopics.filter{$0 != topic}}
    var topics: [String] { plannedTopics ?? [] }
    var networkAuto: Bool? = nil
    var idleThinking: Bool? = nil
    var idleDay: String? = nil
    var idleCount: Int? = nil
    var autoStepDay: String? = nil
    var autoStepCount: Int? = nil
    var reflectionDay: String? = nil
    static let autoStepLimit = 12
    func canAutoStep(at now: Date = Date()) -> Bool {
        foregroundAuto && (autoStepDay != Self.dayKey(now) || (autoStepCount ?? 0) < Self.autoStepLimit)
    }
    mutating func claimAutoStep(at now: Date = Date()) -> Bool {
        guard canAutoStep(at:now) else {return false}
        let key=Self.dayKey(now)
        if autoStepDay != key {autoStepDay=key;autoStepCount=0}
        autoStepCount=(autoStepCount ?? 0)+1
        return true
    }
    mutating func claimReflection(at now: Date = Date()) -> Bool {
        guard foregroundAuto, idleThinking == true, reflectionDay != Self.dayKey(now) else {return false}
        reflectionDay=Self.dayKey(now);return true
    }
    var dailyCount = 0
    var day = ""
    var lastStudy: Date? = nil
    var questions: [String] = []
    static let dailyLimit = 6
    static func dayKey(_ date: Date) -> String {
        let c = Calendar.current.dateComponents([.year,.month,.day],from:date)
        return "\(c.year ?? 0)-\(c.month ?? 0)-\(c.day ?? 0)"
    }
    func canStudy(at now: Date = Date()) -> Bool {
        (day != Self.dayKey(now) || dailyCount < Self.dailyLimit) && (lastStudy.map { now.timeIntervalSince($0) >= 0 } ?? true)
    }
    mutating func enqueue(title: String, material: String, source: String) -> Bool {
        let t = String(title.trimmingCharacters(in:.whitespacesAndNewlines).prefix(120))
        let m = String(material.trimmingCharacters(in:.whitespacesAndNewlines).prefix(2400))
        guard !t.isEmpty, !m.isEmpty, queue.count < 100, !queue.contains(where:{$0.material == m && $0.source == source}) else { return false }
        queue.append(StudyItem(title:t,material:m,source:String(source.prefix(200)))); return true
    }
    mutating func complete(id: UUID, summary: String, at now: Date = Date()) -> Bool {
        let s = String(summary.trimmingCharacters(in:.whitespacesAndNewlines).prefix(1000))
        guard canStudy(at:now), !s.isEmpty, s != "...", let i = queue.firstIndex(where:{$0.id == id && $0.summary == nil}) else {return false}
        let d = Self.dayKey(now); if day != d {day=d;dailyCount=0}
        queue[i].summary=s; queue[i].approved = false; sessions += 1; dailyCount += 1; lastStudy=now; affect.studied(); return true
    }
    mutating func addReview(id: UUID, text: String) -> Bool {
        let t = String(text.trimmingCharacters(in:.whitespacesAndNewlines).prefix(800))
        guard !t.isEmpty, t != "...", queue.contains(where: {$0.id == id && $0.summary != nil}), !reviewLog.contains(where: {$0.itemID == id}) else { return false }
        var log = reviewLog; log.append(StudyReview(itemID:id,text:t)); reviews = Array(log.suffix(100)); return true
    }
    func dueReview(at now: Date = Date()) -> StudyItem? {
        queue.filter { $0.approved == true && $0.summary != nil && ($0.nextReview ?? $0.created) <= now }
            .sorted { ($0.nextReview ?? $0.created) < ($1.nextReview ?? $1.created) }.first
    }
    mutating func scheduleReview(id: UUID, remembered: Bool, at now: Date = Date()) -> Bool {
        guard let i = queue.firstIndex(where:{$0.id == id && $0.approved == true && $0.summary != nil}) else {return false}
        let intervals = [1,3,7,14,30]
        let stage = remembered ? min(intervals.count-1,max(-1,queue[i].reviewStage ?? -1)+1) : 0
        queue[i].reviewStage = stage
        queue[i].nextReview = Calendar.current.date(byAdding:.day,value:intervals[stage],to:now) ?? now.addingTimeInterval(Double(intervals[stage])*86400)
        return true
    }
    mutating func claimIdleThought(at now: Date = Date()) -> Bool {
        guard foregroundAuto, idleThinking == true, affect.energy >= 25 else {return false}
        let key = Self.dayKey(now)
        if idleDay != key {idleDay=key;idleCount=0}
        guard (idleCount ?? 0) < 1 else {return false}
        idleCount = (idleCount ?? 0)+1
        return true
    }
    mutating func planTopic(_ topic: String) -> Bool {
        let value = topic.trimmingCharacters(in:.whitespacesAndNewlines)
        guard !value.isEmpty, value.count <= 60, !value.contains("://"), !value.contains("@"),
              !topics.contains(value), topics.count < 20 else {return false}
        plannedTopics = topics + [value]
        return true
    }
    mutating func removeTopic(_ topic: String) {
        plannedTopics = topics.filter {$0 != topic}
    }
    mutating func addQuestion(_ question: String) {
        let q = String(question.trimmingCharacters(in:.whitespacesAndNewlines).prefix(250))
        guard !q.isEmpty, !questions.contains(q) else {return}
        questions.append(q); if questions.count > 30 {questions.removeFirst()}
    }
}
