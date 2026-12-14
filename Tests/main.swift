import Foundation
var g = Growth()
g.remember("苹果是水果",source:"资料")
g.remember("苹果是水果",source:"资料")
assert(g.memories.count == 1)
g.remember("Swift 是编程语言",source:"资料")
assert(g.recall("苹果").first?.text == "苹果是水果")
g.feedback(true); assert(g.confidence == 53)
assert(g.improve("先检查来源，再回答。")); assert(g.revision == 1)
assert(!g.improve("")); assert(!g.improve(String(repeating:"a",count:501)))
g.append("你","你好")
let url=FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString).appendingPathComponent("mind.json")
let store=GrowthStore(url:url);try store.save(g);let loaded=try store.load();assert(loaded.messages.count==1 && loaded.revision==1 && loaded.memories.count==2)
try FileManager.default.removeItem(at:url.deletingLastPathComponent())
print("PASS: dedup, retrieval, feedback, strategy validation, revision, persistence")
var l = LearningState()
assert(!l.enqueue(title:"",material:"x",source:"test"))
for i in 0..<8 {assert(l.enqueue(title:"标题\(i)",material:"资料\(i)",source:"test"))}
assert(!l.enqueue(title:"重复",material:"资料0",source:"test"))
let now = Date()
assert(!l.complete(id:l.queue[0].id,summary:"",at:now))
for i in 0..<6 {assert(l.complete(id:l.queue[i].id,summary:"摘要\(i)",at:now))}
assert(!l.complete(id:l.queue[6].id,summary:"摘要",at:now))
assert(l.complete(id:l.queue[6].id,summary:"摘要",at:now.addingTimeInterval(86400)))
assert(!l.complete(id:l.queue[6].id,summary:"重复",at:now.addingTimeInterval(86400)))
for _ in 0..<50 {l.affect.feedback(false)}
assert(l.affect.valence == 0 && l.affect.energy == 0)
l.affect.rest();assert(l.affect.energy == 15)
l.addQuestion("为什么？");l.addQuestion("为什么？");assert(l.questions.count == 1)
g.life = l
let roundTrip = try JSONDecoder().decode(Growth.self,from:JSONEncoder().encode(g));assert(roundTrip.life == l)
var legacy = try JSONSerialization.jsonObject(with:JSONEncoder().encode(g)) as! [String:Any];legacy.removeValue(forKey:"learning")
let migrated = try JSONDecoder().decode(Growth.self,from:JSONSerialization.data(withJSONObject:legacy));assert(migrated.life.sessions == 0 && migrated.memories.count == g.memories.count)
print("PASS: queue, duplicate prevention, empty summary rejection, daily cap/reset, affect bounds, rest, questions, persistence, legacy migration")
var search = Growth()
search.remember("苹果手机使用 iOS",source:"用户")
search.remember("苹果是水果",source:"书")
search.remember("香蕉是水果",source:"书")
assert(search.recall("苹果手机").first?.text == "苹果手机使用 iOS")
assert(search.recall("量子纠缠").isEmpty)
assert(search.recall("iOS").count == 1)
assert(!l.addReview(id:l.queue[7].id,text:"未完成"))
assert(!l.addReview(id:l.queue[0].id,text:" "))
assert(l.addReview(id:l.queue[0].id,text:"摘要遗漏了例子"))
assert(!l.addReview(id:l.queue[0].id,text:"重复"))
g.life=l
let restored = try JSONDecoder().decode(Growth.self,from:JSONEncoder().encode(g))
assert(restored.life.reviewLog.count == 1)
var old = try JSONSerialization.jsonObject(with:JSONEncoder().encode(g)) as! [String:Any]
var oldLife = old["learning"] as! [String:Any];oldLife.removeValue(forKey:"reviews");old["learning"]=oldLife
let v03 = try JSONDecoder().decode(Growth.self,from:JSONSerialization.data(withJSONObject:old))
assert(v03.life.reviewLog.isEmpty && v03.life.sessions == l.sessions)
print("PASS: ranked Chinese/Latin lexical search, irrelevant exclusion, review validation, review persistence, v0.3 migration")
var k = Growth()
assert(k.life.enqueue(title:"实验资料",material:"海豚是哺乳动物。",source:"教科书"))
let kid = k.life.queue[0].id
assert(!k.approveStudy(kid))
assert(k.life.complete(id:kid,summary:"海豚属于哺乳动物"))
assert(!k.approveStudy(kid))
assert(k.recall("海豚").isEmpty)
k.remember("海豚是鱼",source:"AI总结·待核实：旧资料")
assert(k.recall("海豚").isEmpty)
assert(k.life.addReview(id:kid,text:"与原文一致，但没有独立核验"))
assert(k.approveStudy(kid));assert(!k.approveStudy(kid))
assert(k.recall("海豚").count == 1 && k.life.queue[0].approved == true)
k.speakReplies = true
let kRound = try JSONDecoder().decode(Growth.self,from:JSONEncoder().encode(k))
assert(kRound.speakReplies == true && kRound.life.queue[0].approved == true)
k.revokeStudy(kid);assert(k.recall("海豚").isEmpty)
assert(k.approveStudy(kid));let mid = k.recall("海豚")[0].id
k.deleteMemory(mid);assert(k.life.queue[0].approved == false && k.recall("海豚").isEmpty)
assert(k.approveStudy(kid));k.deleteStudy(kid)
assert(k.recall("海豚").isEmpty && k.life.queue.isEmpty && k.life.reviewLog.isEmpty)
var oldK = try JSONSerialization.jsonObject(with:JSONEncoder().encode(kRound)) as! [String:Any]
oldK.removeValue(forKey:"speakReplies")
var oldKL = oldK["learning"] as! [String:Any];var oldQ = oldKL["queue"] as! [[String:Any]];oldQ[0].removeValue(forKey:"approved");oldKL["queue"] = oldQ;oldK["learning"] = oldKL
let kLegacy = try JSONDecoder().decode(Growth.self,from:JSONSerialization.data(withJSONObject:oldK));assert(kLegacy.speakReplies == nil && kLegacy.life.queue[0].approved == nil)
print("PASS: review/approval gating, legacy unverified recall exclusion, provenance, revoke/delete consistency, voice preference and migration")

var plan = LearningState()
assert(plan.networkAuto == nil && plan.topics.isEmpty)
assert(!plan.planTopic("  "))
assert(!plan.planTopic("https://example.org"))
assert(plan.planTopic("天文学"))
assert(!plan.planTopic("天文学"))
plan.networkAuto = true
let restoredPlan = try JSONDecoder().decode(LearningState.self,from:JSONEncoder().encode(plan))
assert(restoredPlan.topics == ["天文学"] && restoredPlan.networkAuto == true)
plan.removeTopic("天文学");assert(plan.topics.isEmpty)
for i in 0..<20 {assert(plan.planTopic("主题\(i)"))}
assert(!plan.planTopic("额外主题"))
assert(kLegacy.life.topics.isEmpty && kLegacy.life.networkAuto == nil)
print("PASS: planned topic limits, deduplication, persistence, legacy migration, opt-in defaults")

var person = Growth()
person.initializeProfile()
assert(person.profile.conversations == 0)
assert(!person.profile.proactiveEnabled)
person.feedback(false)
assert(person.profile.corrections == 1 && person.profile.carefulness == 62)
assert(person.life.affect.tension == 26)
person.life.affect.rest()
assert(person.life.affect.tension == 14)
person.recordExperience(.study,"天文学")
assert(person.profile.completedStudies == 1 && person.profile.notices.isEmpty)
person.profile.proactiveEnabled = true
person.recordExperience(.review,"天文学")
assert(person.profile.reviews == 1 && person.profile.notices.count == 1)
for _ in 0..<150 {person.recordExperience(.question,"本地学习问题")}
assert(person.profile.experiences.count == 120 && person.profile.notices.count == 20)
let personRound = try JSONDecoder().decode(Growth.self,from:JSONEncoder().encode(person))
assert(personRound.profile.corrections == 1 && personRound.profile.notices.count == 20)
assert(personRound.selfModel.contains("不具备已证实的意识"))
var migratedPerson = kLegacy
migratedPerson.initializeProfile()
assert(migratedPerson.profile.completedStudies == migratedPerson.life.sessions)
let oldPersonCount = migratedPerson.profile.completedStudies
migratedPerson.initializeProfile()
assert(migratedPerson.profile.completedStudies == oldPersonCount)
var idle = LearningState()
assert(!idle.claimIdleThought(at:now))
idle.foregroundAuto = true
assert(!idle.claimIdleThought(at:now))
idle.idleThinking = true
assert(idle.claimIdleThought(at:now))
assert(!idle.claimIdleThought(at:now))
assert(idle.claimIdleThought(at:now.addingTimeInterval(172800)))
idle.affect.energy = 0
assert(!idle.claimIdleThought(at:now.addingTimeInterval(345600)))
print("PASS: experience persistence, bounded notices, simulated affect, profile migration and daily local thinking opt-in")


var evaluation = Growth()
assert(evaluation.capabilityChecks.isEmpty)
evaluation.recordCheck(CapabilityCheck(model:"Qwen2.5 0.5B",revision:0,passed:5,total:4,seconds:2))
assert(evaluation.capabilityChecks.isEmpty)
for i in 0..<45 {
    evaluation.recordCheck(CapabilityCheck(model:"test model",revision:i,passed:3,total:4,seconds:10))
}
assert(evaluation.capabilityChecks.count == 40)
assert(evaluation.capabilityChecks.first?.revision == 5)
let evaluationRound = try JSONDecoder().decode(Growth.self,from:JSONEncoder().encode(evaluation))
assert(evaluationRound.capabilityChecks.last?.revision == 44)
assert(kLegacy.capabilityChecks.isEmpty)
var reviewPlan = LearningState()
let reviewDate = Date(timeIntervalSince1970:1_800_000_000)
assert(reviewPlan.enqueue(title:"复习测试",material:"地球绕太阳公转",source:"测试"))
let reviewID = reviewPlan.queue[0].id
assert(reviewPlan.complete(id:reviewID,summary:"地球公转",at:reviewDate))
assert(reviewPlan.dueReview(at:reviewDate) == nil)
assert(!reviewPlan.scheduleReview(id:reviewID,remembered:true,at:reviewDate))
reviewPlan.queue[0].approved = true
reviewPlan.queue[0].created = reviewDate
assert(reviewPlan.dueReview(at:reviewDate)?.id == reviewID)
assert(reviewPlan.scheduleReview(id:reviewID,remembered:true,at:reviewDate))
assert(reviewPlan.queue[0].reviewStage == 0)
assert(reviewPlan.dueReview(at:reviewDate) == nil)
let reviewNext = reviewPlan.queue[0].nextReview!
assert(reviewPlan.dueReview(at:reviewNext)?.id == reviewID)
assert(reviewPlan.scheduleReview(id:reviewID,remembered:true,at:reviewNext))
assert(reviewPlan.queue[0].reviewStage == 1)
assert(reviewPlan.scheduleReview(id:reviewID,remembered:false,at:reviewNext))
assert(reviewPlan.queue[0].reviewStage == 0)
let reviewRound = try JSONDecoder().decode(LearningState.self,from:JSONEncoder().encode(reviewPlan))
assert(reviewRound.queue[0].nextReview == reviewPlan.queue[0].nextReview)
print("PASS: fixed-task evaluation history limits and migration, approved-only review scheduling and persistence")


var backupSample = Growth()
assert(backupSample.validateBackup())
backupSample.life.foregroundAuto = true
backupSample.life.networkAuto = true
backupSample.life.idleThinking = true
backupSample.remember("测试知识",source:"测试来源")
let backupData = try JSONEncoder().encode(backupSample)
var recoveredBackup = try JSONDecoder().decode(Growth.self,from:backupData)
assert(recoveredBackup.validateBackup())
recoveredBackup.prepareRestoredBackup()
assert(!recoveredBackup.life.foregroundAuto && recoveredBackup.life.networkAuto == false && recoveredBackup.life.idleThinking == false)
assert(recoveredBackup.memories.count == 1)
var badBackup = recoveredBackup
badBackup.confidence = 101
assert(!badBackup.validateBackup())
badBackup = recoveredBackup
badBackup.life.plannedTopics = ["https://example.org"]
assert(!badBackup.validateBackup())
badBackup = recoveredBackup
badBackup.messages = [Message(role:"你",text:"测试")]
badBackup.messages.append(badBackup.messages[0])
assert(!badBackup.validateBackup())
print("PASS: backup validation, data preservation, duplicate ID rejection and restore automation shutdown")


var oldBrand = Growth()
oldBrand.name = "初生"
oldBrand.append("你","测试原有对话")
oldBrand.append("初生","测试原有回答")
oldBrand.remember("保留原有知识",source:"用户确认")
let oldReplyID=oldBrand.messages[1].id
oldBrand.migrateBrand()
assert(oldBrand.name=="知微" && oldBrand.messages[1].role=="知微")
assert(oldBrand.messages[1].id==oldReplyID && oldBrand.memories.count==1)
oldBrand.name="自定义名称"
oldBrand.migrateBrand()
assert(oldBrand.name=="自定义名称")
var customBrand=Growth()
customBrand.name="另一个名字";customBrand.migrateBrand()
assert(customBrand.name=="另一个名字")
assert(!oldBrand.rateMessage(oldBrand.messages[0].id,positive:true))
assert(oldBrand.rateMessage(oldReplyID,positive:false))
assert(!oldBrand.rateMessage(oldReplyID,positive:false))
assert(oldBrand.profile.corrections==1 && oldBrand.messageRatings?[oldReplyID]==false)
oldBrand.pendingStrategy="先核对原文再回答"
let brandRound=try JSONDecoder().decode(Growth.self,from:JSONEncoder().encode(oldBrand))
assert(brandRound.name=="自定义名称" && brandRound.pendingStrategy=="先核对原文再回答")
assert(brandRound.messageRatings?[oldReplyID]==false)
var autoBudget=LearningState()
assert(!autoBudget.claimAutoStep(at:now))
autoBudget.foregroundAuto=true
for _ in 0..<LearningState.autoStepLimit {assert(autoBudget.claimAutoStep(at:now))}
assert(!autoBudget.claimAutoStep(at:now))
assert(autoBudget.claimAutoStep(at:now.addingTimeInterval(172800)))
assert(!autoBudget.claimReflection(at:now))
autoBudget.idleThinking=true
assert(autoBudget.claimReflection(at:now))
assert(!autoBudget.claimReflection(at:now))
let excerptMaterial=String(repeating:"基础资料。",count:70)+"量子纠缠涉及量子系统间的关联。"
assert(RecallIndex.bestExcerpt(excerptMaterial,for:"量子纠缠").contains("量子纠缠"))
var contextGrowth=Growth()
assert(contextGrowth.life.enqueue(title:"量子知识",material:excerptMaterial,source:"公开资料测试"))
let contextID=contextGrowth.life.queue[0].id
assert(contextGrowth.life.complete(id:contextID,summary:"量子纠缠的知识"))
assert(contextGrowth.referenceContext("量子纠缠").isEmpty)
assert(contextGrowth.life.addReview(id:contextID,text:"已完成文本对照"))
assert(contextGrowth.approveStudy(contextID))
assert(contextGrowth.referenceContext("量子纠缠").contains("公开资料测试"))
assert(contextGrowth.referenceContext("量子纠缠").contains("量子纠缠涉及"))
print("PASS: brand migration, per-message rating persistence, daily automation budgets and original-source recall")


var retryPlan=LearningState()
assert(retryPlan.failedTopics.isEmpty)
retryPlan.recordFailedTopic("天文学")
retryPlan.recordFailedTopic("天文学")
retryPlan.recordFailedTopic("https://example.org")
assert(retryPlan.failedTopics==["天文学"])
let retryRound=try JSONDecoder().decode(LearningState.self,from:JSONEncoder().encode(retryPlan))
assert(retryRound.failedTopics==["天文学"])
assert(retryPlan.retryFailedTopic("天文学"))
assert(retryPlan.topics==["天文学"] && retryPlan.failedTopics.isEmpty)
assert(!retryPlan.retryFailedTopic("天文学"))
var retryBackup=Growth()
retryBackup.life=retryPlan
assert(retryBackup.validateBackup())
print("PASS: failed-topic retention, retry, duplicate handling and backup validation")


var memoryCandidate=Growth()
assert(memoryCandidate.answerMode == .balanced)
memoryCandidate.suggestMemory(from:"我喜欢天文学")
assert(memoryCandidate.memorySuggestions.isEmpty)
memoryCandidate.suggestMemories=true
memoryCandidate.suggestMemory(from:"我喜欢天文学")
memoryCandidate.suggestMemory(from:"我喜欢天文学")
memoryCandidate.suggestMemory(from:"请记住我的密码")
assert(memoryCandidate.memorySuggestions.count==1 && memoryCandidate.memories.isEmpty)
let suggestionID=memoryCandidate.memorySuggestions[0].id
assert(memoryCandidate.resolveMemorySuggestion(suggestionID,accept:true))
assert(memoryCandidate.memories.count==1 && memoryCandidate.memorySuggestions.isEmpty)
memoryCandidate.answerMode = .detailed
let memoryCandidateRound=try JSONDecoder().decode(Growth.self,from:JSONEncoder().encode(memoryCandidate))
assert(memoryCandidateRound.answerMode.budget==384)
assert(memoryCandidateRound.validateBackup())
var comparison=Growth()
for (name,source) in [("天文学基础","来源甲 · 第1页"),("天文学续篇","来源甲 · 第2页"),("天文学研究","来源乙")] {
    assert(comparison.life.enqueue(title:name,material:"天文学研究恒星和星系。",source:source))
    let id=comparison.life.queue.last!.id
    assert(comparison.life.complete(id:id,summary:"恒星和星系"))
    assert(comparison.life.addReview(id:id,text:"对照原文"))
    assert(comparison.approveStudy(id))
}
assert(comparison.comparisonSources(for:"天文学").count==2)
assert(comparison.relatedStudyItems(to:comparison.life.queue[0]).count==2)
comparison.recordExperience(.study,"天文学")
assert(comparison.recentGrowthReport(days:7).contains("学习：1"))
print("PASS: memory candidate confirmation, reply modes, distinct-source recall, knowledge associations and activity reporting")


assert(LocalCalculator.evaluate("(12+8)×3")==60)
assert(LocalCalculator.evaluate("2+3*4")==14)
assert(LocalCalculator.evaluate("-(2.5+1.5)/2")==(-2))
assert(LocalCalculator.evaluate("1/0")==nil)
assert(LocalCalculator.evaluate("2(3)")==nil)
assert(LocalCalculator.evaluate("1+")==nil)
assert(LocalCalculator.evaluate("1.2.3")==nil)
assert(LocalCalculator.evaluate("a+1")==nil)
assert(LocalCalculator.evaluate(String(repeating:"(",count:30)+"1"+String(repeating:")",count:30))==nil)
var toolsGrowth=Growth()
assert(toolsGrowth.addNote("本地笔记"))
assert(!toolsGrowth.addNote(" "))
assert(toolsGrowth.addTask("测试事项",due:now))
let taskId=toolsGrowth.tasks[0].id
toolsGrowth.toggleTask(taskId)
assert(toolsGrowth.tasks[0].done)
toolsGrowth.recordTrial(StrategyTrial(model:"测试模型",revision:0,candidate:"先核对资料",baseline:2,proposed:3,total:4))
assert(toolsGrowth.trials.count==1 && toolsGrowth.strategy != "先核对资料")
let toolRound=try JSONDecoder().decode(Growth.self,from:JSONEncoder().encode(toolsGrowth))
assert(toolRound.notes.count==1 && toolRound.tasks[0].done && toolRound.trials[0].proposed==3)
assert(toolRound.validateBackup())
assert(kLegacy.notes.isEmpty && kLegacy.tasks.isEmpty && kLegacy.trials.isEmpty)
toolsGrowth.deleteTask(taskId)
assert(toolsGrowth.tasks.isEmpty)
print("PASS: restricted arithmetic, local note and task persistence, strategy trial without automatic adoption and legacy migration")


assert(LocalIntent.parse("帮我算一下 2+3") == .calculate("2+3"))
assert(LocalIntent.parse("保存笔记：学习 Swift") == .note("学习 Swift"))
assert(LocalIntent.parse("现在几点？") == .today)
assert(LocalIntent.parse("查看待办") == .pendingTasks)
assert(LocalIntent.parse("制定计划：学习数学") == .plan("学习数学"))
assert(LocalIntent.parse("讨论如何保存笔记")==nil)
assert(LocalIntent.parse("保存笔记：")==nil)
var agendaSample=Growth()
assert(agendaSample.pendingTaskSummary().contains("没有未完成"))
assert(agendaSample.addTask("复习知识",due:now))
assert(agendaSample.pendingTaskSummary().contains("复习知识"))
agendaSample.toggleTask(agendaSample.tasks[0].id)
assert(agendaSample.pendingTaskSummary().contains("没有未完成"))
print("PASS: explicit local intent routing and agenda summaries")


var styleSample=Growth()
assert(styleSample.conversationStyle == .natural)
styleSample.conversationStyle = .academic
assert(styleSample.conversationGuidance.contains("证据"))
let styleRound=try JSONDecoder().decode(Growth.self,from:JSONEncoder().encode(styleSample))
assert(styleRound.conversationStyle == .academic)
assert(kLegacy.conversationStyle == .natural)
for _ in 0..<205 {styleSample.feedback(true)}
assert(styleSample.journal.count<=200)
print("PASS: conversation style persistence, legacy defaults and bounded activity journal")

assert(AnswerMode.quick.budget == 64)
assert(AnswerMode.balanced.budget == 192)
assert(AnswerMode.detailed.budget == 384)
print("PASS: performance mode generation budgets")
