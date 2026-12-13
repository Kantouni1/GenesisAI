import SwiftUI

@MainActor struct KnowledgeGraphView: View {
    @ObservedObject var mind: Mind
    @State private var selected: UUID? = nil
    private var nodes:[StudyItem] {Array(mind.growth.life.queue.filter{$0.approved == true}.suffix(12))}
    private func position(_ index:Int,count:Int,size:CGSize)->CGPoint {
        let angle=Double(index)*2*Double.pi/Double(max(1,count))-Double.pi/2
        let radius=max(10,min(size.width,size.height)*0.36)
        return CGPoint(x:size.width/2+radius*CGFloat(cos(angle)),y:size.height/2+radius*CGFloat(sin(angle)))
    }
    var body:some View {
        List {
            Section("知识星图") {
                if nodes.isEmpty {Text("收录资料后，星图会显示实际知识关联。").foregroundColor(.secondary)}
                else {
                    GeometryReader {geo in
                        let items=nodes
                        ZStack {
                            Canvas{ctx,size in
                                for i in items.indices {
                                    let related=Set(mind.growth.relatedStudyItems(to:items[i],limit:12).map(\.id))
                                    for j in items.indices where j>i && related.contains(items[j].id) {
                                        var edge=Path();edge.move(to:position(i,count:items.count,size:size));edge.addLine(to:position(j,count:items.count,size:size))
                                        ctx.stroke(edge,with:.color(Color.purple.opacity(0.45)),lineWidth:1)
                                    }
                                }
                            }.accessibilityHidden(true)
                            ForEach(Array(items.enumerated()),id:\.element.id){i,item in
                                Button {selected=item.id} label:{
                                    ZStack {
                                        Circle().fill(selected==item.id ? Color.cyan:Color.purple.opacity(0.75)).frame(width:28,height:28)
                                        Text(String(i+1)).font(.caption.bold()).foregroundColor(.white)
                                    }
                                }.buttonStyle(.plain).position(position(i,count:items.count,size:geo.size)).accessibilityLabel(item.title)
                            }
                        }
                    }.frame(height:260)
                    Text("连线根据已批准资料的词语重合生成，不代表因果、准确性或语义证明。").font(.caption)
                    ForEach(Array(nodes.enumerated()),id:\.element.id){i,item in
                        Button {selected=item.id} label:{HStack{Text("\(i+1). \(item.title)");Spacer();if selected==item.id{Image(systemName:"checkmark")}}}
                    }
                }
            }
            if let item=nodes.first(where:{$0.id==selected}) {
                Section("选中资料") {
                    Text(item.title).font(.headline)
                    Text(item.source).font(.caption)
                    Text(item.material).textSelection(.enabled)
                    ForEach(mind.growth.relatedStudyItems(to:item)){other in
                        VStack(alignment:.leading){Text(other.title);Text(other.source).font(.caption).foregroundColor(.secondary)}
                    }
                }
            }
        }.navigationTitle("知识星图")
    }
}
