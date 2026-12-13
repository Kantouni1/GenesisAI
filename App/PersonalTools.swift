import Foundation

struct LocalNote: Codable, Identifiable {
    var id=UUID()
    var text:String
    var date=Date()
}
struct LocalTask: Codable, Identifiable {
    var id=UUID()
    var title:String
    var due:Date
    var done=false
}
struct StrategyTrial: Codable, Identifiable {
    var id=UUID()
    var date=Date()
    var model:String
    var revision:Int
    var candidate:String
    var baseline:Int
    var proposed:Int
    var total:Int
}
enum LocalCalculator {
    // Restricted arithmetic grammar: numbers, parentheses, four operators.
    // No expression evaluation, scripting, identifiers or external calls.
    static func evaluate(_ input:String) -> Double? {
        let normalized=input.replacingOccurrences(of:"×",with:"*").replacingOccurrences(of:"÷",with:"/").replacingOccurrences(of:"−",with:"-").filter{!$0.isWhitespace}
        guard !normalized.isEmpty,normalized.count<=160 else{return nil}
        var p=Parser(chars:Array(normalized))
        guard let value=p.expression(),p.index==p.chars.count,value.isFinite else{return nil}
        return value
    }
    private struct Parser {
        var chars:[Character]
        var index=0
        var depth=0
        var peek:Character? {index<chars.count ? chars[index]:nil}
        mutating func take(_ c:Character)->Bool {guard peek==c else{return false};index+=1;return true}
        mutating func expression()->Double? {
            guard var v=term() else{return nil}
            while let op=peek,op=="+" || op=="-" {
                index+=1;guard let rhs=term() else{return nil}
                v=op=="+" ? v+rhs:v-rhs
                guard v.isFinite else{return nil}
            }
            return v
        }
        mutating func term()->Double? {
            guard var v=factor() else{return nil}
            while let op=peek,op=="*" || op=="/" {
                index+=1;guard let rhs=factor(),op != "/" || rhs != 0 else{return nil}
                v=op=="*" ? v*rhs:v/rhs
                guard v.isFinite else{return nil}
            }
            return v
        }
        mutating func factor()->Double? {
            guard depth<24 else{return nil}
            depth+=1;defer{depth-=1}
            if take("-"){guard let v=factor() else{return nil};return -v}
            if take("+"){return factor()}
            if take("("){guard let v=expression(),take(")") else{return nil};return v}
            let start=index
            while let c=peek,("0123456789.".contains(c)){index+=1}
            guard index>start else{return nil}
            return Double(String(chars[start..<index]))
        }
    }
}
extension Growth {
    mutating func addNote(_ value:String)->Bool {
        let text=String(value.trimmingCharacters(in:.whitespacesAndNewlines).prefix(2000))
        guard !text.isEmpty,notes.count<100 else{return false}
        notesData=notes+[LocalNote(text:text)];return true
    }
    mutating func addTask(_ value:String,due:Date)->Bool {
        let text=String(value.trimmingCharacters(in:.whitespacesAndNewlines).prefix(160))
        guard !text.isEmpty,tasks.count<100 else{return false}
        tasksData=tasks+[LocalTask(title:text,due:due)];return true
    }
    mutating func toggleTask(_ id:UUID) {
        var values=tasks
        guard let i=values.firstIndex(where:{$0.id==id}) else{return}
        values[i].done.toggle();tasksData=values
    }
    mutating func deleteTask(_ id:UUID){tasksData=tasks.filter{$0.id != id}}
    mutating func deleteNote(_ id:UUID){notesData=notes.filter{$0.id != id}}
    mutating func recordTrial(_ trial:StrategyTrial){
        guard trial.total>0,(0...trial.total).contains(trial.baseline),(0...trial.total).contains(trial.proposed) else{return}
        trialsData=Array((trials+[trial]).suffix(20))
    }
}


enum LocalIntent: Equatable {
    case calculate(String), note(String), today, pendingTasks, plan(String)
    static func parse(_ input:String)->LocalIntent? {
        let t=input.trimmingCharacters(in:.whitespacesAndNewlines)
        func argument(_ prefixes:[String])->String? {
            guard let p=prefixes.first(where:{t.hasPrefix($0)}) else{return nil}
            let value=String(t.dropFirst(p.count)).trimmingCharacters(in:.whitespacesAndNewlines)
            return value.isEmpty ? nil:value
        }
        if ["今天几号","今天几号？","现在几点","现在几点？","今天日期","当前时间"].contains(t){return .today}
        if ["查看待办","我的待办","查看日程","我有哪些待办","我有哪些待办？"].contains(t){return .pendingTasks}
        if let a=argument(["计算：","计算:","帮我计算","帮我算一下","算一下"]){return .calculate(a)}
        if let a=argument(["保存笔记：","保存笔记:","帮我记笔记：","帮我记笔记:"]){return .note(a)}
        if let a=argument(["制定计划：","制定计划:","帮我制定计划：","帮我制定计划:"]){return .plan(a)}
        return nil
    }
}
extension Growth {
    func pendingTaskSummary() -> String {
        let items=tasks.filter{!$0.done}.sorted{$0.due<$1.due}
        if items.isEmpty{return "没有未完成的本地日程。"}
        let formatter=DateFormatter()
        formatter.dateStyle = .medium;formatter.timeStyle = .short
        let text=items.prefix(10).enumerated().map{"\($0.offset+1). \($0.element.title) · \(formatter.string(from:$0.element.due))"}.joined(separator:"\n")
        return "本地未完成日程（\(items.count)项）：\n"+text+(items.count>10 ? "\n仅显示最近10项。":"")
    }
}
