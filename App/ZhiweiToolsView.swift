import SwiftUI

@MainActor struct ZhiweiToolsView: View {
    @ObservedObject var mind:Mind
    @State private var expression=""
    @State private var answer=""
    @State private var note=""
    @State private var task=""
    @State private var due=Date()
    private var blocked:Bool {mind.busy || mind.storageBlocked}
    var body:some View {
        List {
            Section("本地计算器") {
                TextField("例如 (12+8)×3",text:$expression)
                Button("计算"){answer=LocalCalculator.evaluate(expression).map{String(format:"%.12g",$0)} ?? "表达式无效或除数为零"}
                    .disabled(expression.isEmpty)
                if !answer.isEmpty {Text(answer).font(.title2.monospacedDigit()).textSelection(.enabled)}
                Text("确定性计算，不经过模型；支持小数、括号及四则运算。").font(.caption)
            }
            Section("私人笔记") {
                TextEditor(text:$note).frame(minHeight:90)
                Button("保存笔记"){mind.addLocalNote(note);note=""}.disabled(blocked || note.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty || mind.growth.notes.count>=100)
                ForEach(Array(mind.growth.notes.reversed())){item in
                    VStack(alignment:.leading,spacing:5){Text(item.text).textSelection(.enabled);Text(item.date,style:.date).font(.caption);Button("删除",role:.destructive){mind.deleteLocalNote(item.id)}.disabled(blocked)}
                }
            }
            Section("本地日程") {
                TextField("事项",text:$task)
                DatePicker("计划时间",selection:$due)
                Button("添加日程"){mind.addLocalTask(task,due:due);task=""}.disabled(blocked || task.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty || mind.growth.tasks.count>=100)
                ForEach(mind.growth.tasks.sorted{$0.due<$1.due}){item in
                    HStack {
                        Button{mind.toggleLocalTask(item.id)} label:{Image(systemName:item.done ? "checkmark.circle.fill":"circle")}.buttonStyle(.plain).disabled(blocked).accessibilityLabel(item.done ? "标记未完成":"标记完成")
                        VStack(alignment:.leading){Text(item.title).strikethrough(item.done);Text(item.due,style:.date).font(.caption);Text(item.due,style:.time).font(.caption)}
                        Spacer()
                        Button(role:.destructive){mind.deleteLocalTask(item.id)} label:{Image(systemName:"trash")}.buttonStyle(.plain).disabled(blocked).accessibilityLabel("删除日程")
                    }
                }
                Text("仅保存在知微内，不访问系统日历，也不会在后台发送提醒。").font(.caption)
            }
        }.navigationTitle("本地工具")
    }
}
