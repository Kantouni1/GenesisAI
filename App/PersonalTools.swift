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
