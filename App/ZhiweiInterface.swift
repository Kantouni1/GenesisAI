import SwiftUI
import Foundation
import UIKit

// Animation is tied to actual app state. Idle and reduced-motion states draw
// a static illustration, and background scenes stop scheduling frames.
enum CorePhase {
    case offline, idle, thinking, learning, listening
    var tint:Color {
        switch self {
        case .offline:return .gray
        case .idle:return Color(red:0.48,green:0.53,blue:0.96)
        case .thinking:return Color(red:0.27,green:0.76,blue:1)
        case .learning:return Color(red:0.66,green:0.40,blue:0.96)
        case .listening:return Color(red:0.40,green:0.88,blue:0.85)
        }
    }
    static func state(ready:Bool,busy:Bool,status:String,listening:Bool=false)->CorePhase {
        if listening{return .listening}
        if busy{return ["学习","资料","读取","复核","比较"].contains(where:{status.contains($0)}) ? .learning : .thinking}
        return ready ? .idle:.offline
    }
}
struct ZhiweiCore: View {
    let state:CorePhase
    var compact=false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var phase
    private var animate:Bool {
        state != .offline && state != .idle && !reduceMotion && phase == .active &&
        !ProcessInfo.processInfo.isLowPowerModeEnabled &&
        ProcessInfo.processInfo.thermalState != .serious && ProcessInfo.processInfo.thermalState != .critical
    }
    var body:some View {
        TimelineView(.animation(minimumInterval:1.0/20,paused:!animate)){timeline in
            Canvas{context,size in
                let t=animate ? timeline.date.timeIntervalSinceReferenceDate:0
                let center=CGPoint(x:size.width/2,y:size.height/2)
                let r=min(size.width,size.height)*0.37
                let tint=state.tint
                let purple=Color(red:0.65,green:0.39,blue:0.95)
                let halo=Path(ellipseIn:CGRect(x:center.x-r*1.3,y:center.y-r*1.3,width:r*2.6,height:r*2.6))
                context.fill(halo,with:.radialGradient(Gradient(colors:[tint.opacity(0.24),purple.opacity(0.06),.clear]),center:center,startRadius:0,endRadius:r*1.3))
                for ring in 0..<3 {
                    let angle=Double(ring)*1.05+t*(ring==1 ? -0.18:0.12)
                    let rx=r*CGFloat(0.76+Double(ring)*0.12)
                    let ry=rx*0.40
                    func point(_ a:Double)->CGPoint {
                        let x=rx*CGFloat(cos(a)),y=ry*CGFloat(sin(a))
                        return CGPoint(x:center.x+x*CGFloat(cos(angle))-y*CGFloat(sin(angle)),y:center.y+x*CGFloat(sin(angle))+y*CGFloat(cos(angle)))
                    }
                    var orbit=Path();orbit.move(to:point(0))
                    for i in 1...48 {orbit.addLine(to:point(Double(i)*2*Double.pi/48))}
                    context.stroke(orbit,with:.color((ring==1 ? purple:tint).opacity(0.55)),style:StrokeStyle(lineWidth:compact ? 0.7:1.1,dash:ring==2 ? [2,4]:[]))
                    let p=point(t*Double(ring+1)*0.7+Double(ring))
                    let d:CGFloat=compact ? 2:3
                    context.fill(Path(ellipseIn:CGRect(x:p.x-d/2,y:p.y-d/2,width:d,height:d)),with:.color(.white.opacity(0.9)))
                }
                let pulse:CGFloat=animate ? CGFloat(1+0.035*sin(t*2)):1
                let h=r*0.82*pulse,w=r*0.32*pulse
                let top=CGPoint(x:center.x,y:center.y-h),bottom=CGPoint(x:center.x,y:center.y+h)
                let left=CGPoint(x:center.x-w,y:center.y),right=CGPoint(x:center.x+w,y:center.y)
                var gem=Path();gem.move(to:top);gem.addLines([right,bottom,left,top])
                context.fill(gem,with:.linearGradient(Gradient(colors:[.white.opacity(0.88),tint,purple.opacity(0.70)]),startPoint:top,endPoint:bottom))
                var facet=Path();facet.move(to:top);facet.addLines([center,left,top])
                context.fill(facet,with:.color(.white.opacity(0.38)))
                var facet2=Path();facet2.move(to:bottom);facet2.addLines([center,right,bottom])
                context.fill(facet2,with:.color(purple.opacity(0.6)))
                context.stroke(gem,with:.color(.white.opacity(0.75)),lineWidth:0.8)
            }
        }.frame(width:compact ? 58:148,height:compact ? 58:148).accessibilityHidden(true)
    }
}

struct ZhiweiMetric: View {
    let title: String
    let value: String
    let symbol: String
    var body: some View {
        VStack(alignment:.leading,spacing:6) {
            Image(systemName:symbol).foregroundColor(.cyan)
            Text(value).font(.title3.monospacedDigit().bold()).lineLimit(1).minimumScaleFactor(0.7)
            Text(title).font(.caption).foregroundColor(.secondary)
        }.frame(maxWidth:.infinity,alignment:.leading)
        .padding(10).background(Color.secondary.opacity(0.07),in:RoundedRectangle(cornerRadius:13))
    }
}

@MainActor struct ZhiweiDashboard: View {
    @ObservedObject var mind: Mind
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var body: some View {
        VStack(spacing:10) {
            ZhiweiCore(state:CorePhase.state(ready:mind.ready,busy:mind.busy,status:mind.status))
            Text(mind.growth.name).font(.title.bold())
            Text(mind.growth.life.affect.label+" · "+mind.activeModel)
                .font(.caption).foregroundColor(.secondary).multilineTextAlignment(.center)
            HStack(spacing:7) {
                ZhiweiMetric(title:"学习",value:String(mind.growth.life.sessions),symbol:"book")
                ZhiweiMetric(title:"记忆",value:String(mind.growth.memories.count),symbol:"archivebox")
                ZhiweiMetric(title:"策略",value:String(mind.growth.revision),symbol:"arrow.triangle.2.circlepath")
            }
            HStack {
                Text("待学习资料").font(.caption)
                Spacer()
                Text("\(mind.growth.life.queue.filter{$0.summary == nil}.count) 份").font(.caption.monospacedDigit())
            }
            if !mind.growth.life.queue.isEmpty {
                ProgressView(value:Double(mind.growth.life.queue.filter{$0.summary != nil}.count),total:Double(mind.growth.life.queue.count))
                    .animation(reduceMotion ? nil : .easeInOut(duration:0.35),value:mind.growth.life.queue.filter{$0.summary != nil}.count)
            }
            Text("状态与指标来自本地实际记录；人格和情绪为模拟。").font(.caption2).foregroundColor(.secondary)
        }.padding(.vertical,8)
    }
}

@MainActor struct ZhiweiConversation: View {
    @ObservedObject var mind: Mind
    @ObservedObject var voiceInput: VoiceInput
    @Binding var input: String
    @Binding var importer: Bool
    @Binding var selectedTab: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var search = ""
    @State private var showSearch = false
    private var visibleMessages: [Message] {
        let query=search.trimmingCharacters(in:.whitespacesAndNewlines)
        return query.isEmpty ? mind.growth.messages : mind.growth.messages.filter{$0.text.localizedCaseInsensitiveContains(query)}
    }
    private var canRunWithoutModel:Bool {
        guard let intent=LocalIntent.parse(input) else{return false}
        if case .plan = intent {return false}
        return true
    }
    private var canSend: Bool {
        (mind.ready || canRunWithoutModel) && !mind.busy && !mind.storageBlocked && !voiceInput.listening && !voiceInput.preparing && !input.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty
    }
    private func submit() {
        guard canSend else {return}
        let value=input
        input="";search="";showSearch=false
        Task {await mind.send(value)}
    }
    var body: some View {
        VStack(spacing:8) {
            header
            if showSearch {
                HStack {
                    Image(systemName:"magnifyingglass").foregroundColor(.secondary)
                    TextField("搜索本地对话",text:$search)
                    Button("完成"){search="";showSearch=false}.font(.caption)
                }.padding(10).background(Color.secondary.opacity(0.08),in:RoundedRectangle(cornerRadius:12)).padding(.horizontal)
            }
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing:12) {
                        if mind.growth.messages.isEmpty {welcome}
                        else if visibleMessages.isEmpty {Text("没有匹配的对话").foregroundColor(.secondary).padding()}
                        ForEach(visibleMessages){message in bubble(message).id(message.id)}
                        if !mind.streamingReply.isEmpty && search.isEmpty {
                            HStack {
                                VStack(alignment:.leading,spacing:6) {
                                    Text(mind.growth.name+" · 正在生成").font(.caption).foregroundColor(.secondary)
                                    Text(mind.streamingReply).textSelection(.enabled)
                                }.padding(12).background(Color.secondary.opacity(0.08),in:RoundedRectangle(cornerRadius:16))
                                Spacer(minLength:24)
                            }
                        }
                        if mind.busy && search.isEmpty {
                            HStack(spacing:8){
                                ProgressView()
                                Text(mind.status).font(.caption).foregroundColor(.secondary)
                                Spacer()
                            }.padding(.horizontal,12).accessibilityLabel(mind.status)
                        }
                        Color.clear.frame(height:1).id("chat-end")
                    }.padding(.horizontal).padding(.vertical,6)
                }.onChange(of:mind.growth.messages.last?.id){_ in
                    if search.isEmpty {
                        withAnimation(reduceMotion ? nil : .easeOut(duration:0.22)){proxy.scrollTo("chat-end",anchor:.bottom)}
                    }
                }.onChange(of:mind.streamingReply.count){_ in
                    if search.isEmpty {proxy.scrollTo("chat-end",anchor:.bottom)}
                }.onAppear {proxy.scrollTo("chat-end",anchor:.bottom)}
            }
            if !mind.ready {modelControls}
            if let notice=mind.growth.profile.notices.last {
                Button {selectedTab=1} label:{HStack {Image(systemName:"bell.badge");Text(notice.text).lineLimit(1);Spacer();Image(systemName:"chevron.right")}.font(.caption)}.padding(.horizontal,12)
            }
            composer
        }
    }
    private var header: some View {
        HStack(spacing:9) {
            ZhiweiCore(state:CorePhase.state(ready:mind.ready,busy:mind.busy,status:mind.status,listening:voiceInput.listening),compact:true)
            VStack(alignment:.leading,spacing:3) {
                Text(mind.growth.name).font(.title2.bold())
                Text(mind.activeModel+" · "+mind.growth.life.affect.label).font(.caption).foregroundColor(.secondary)
                Text(mind.status).font(.caption2).lineLimit(2)
            }
            Spacer(minLength:4)
            Button {showSearch.toggle();if !showSearch {search=""}} label: {
                Image(systemName:"magnifyingglass").font(.title3)
            }.accessibilityLabel("搜索对话")
            if mind.busy {Button("停止"){mind.stop()}.font(.caption).buttonStyle(.bordered)}
        }.padding(.horizontal,12).padding(.vertical,7).background(.thinMaterial)
    }
    private var welcome: some View {
        VStack(spacing:14) {
            ZhiweiCore(state:CorePhase.state(ready:mind.ready,busy:mind.busy,status:mind.status,listening:voiceInput.listening))
            Text("你好，我是"+mind.growth.name).font(.title2.bold())
            Text("你的本地知识伙伴").font(.subheadline).foregroundColor(.secondary)
            HStack(spacing:8) {
                Button {selectedTab=1} label:{Label("成长计划",systemImage:"sparkles")}
                Button {selectedTab=2} label:{Label("知识资料",systemImage:"books.vertical")}
            }.buttonStyle(.bordered)
            Button {input="制定计划："} label:{Label("制定计划",systemImage:"list.bullet.rectangle")}.font(.caption)
            Button {input="请介绍你的能力和限制"} label:{Label("了解我的能力",systemImage:"questionmark.circle")}.font(.caption)
        }.frame(maxWidth:.infinity).padding(.vertical,16)
    }
    private func bubble(_ message:Message) -> some View {
        let own=message.role=="你"
        return HStack(alignment:.top) {
            if own {Spacer(minLength:24)}
            VStack(alignment:.leading,spacing:7) {
                Text(message.role).font(.caption).foregroundColor(.secondary)
                Text(message.text).textSelection(.enabled)
                HStack(spacing:14) {
                    Button {UIPasteboard.general.string=message.text} label:{Image(systemName:"doc.on.doc")}.accessibilityLabel("复制消息")
                    if own {
                        Button {input=message.text} label:{Image(systemName:"arrow.uturn.backward")}.accessibilityLabel("重新编辑此问题")
                        Button {mind.rememberMessage(message)} label:{Image(systemName:"bookmark")}.disabled(mind.busy).accessibilityLabel("记住用户消息")
                    } else {
                        Button {voiceInput.stop();mind.speak(message.text)} label:{Image(systemName:"speaker.wave.2")}.accessibilityLabel("朗读")
                        Button {mind.rateMessage(message.id,positive:true)} label:{Image(systemName:mind.growth.messageRatings?[message.id] == true ? "hand.thumbsup.fill":"hand.thumbsup")}.disabled(mind.busy || mind.growth.messageRatings?[message.id] != nil).accessibilityLabel("有帮助")
                        Button {mind.rateMessage(message.id,positive:false)} label:{Image(systemName:mind.growth.messageRatings?[message.id] == false ? "hand.thumbsdown.fill":"hand.thumbsdown")}.disabled(mind.busy || mind.growth.messageRatings?[message.id] != nil).accessibilityLabel("需要改进")
                    }
                }.font(.caption).buttonStyle(.plain).foregroundColor(.secondary)
            }.padding(12).background(own ? Color.cyan.opacity(0.13):Color.secondary.opacity(0.08),in:RoundedRectangle(cornerRadius:16))
            if !own {Spacer(minLength:24)}
        }
    }
    private var composer: some View {
        VStack(spacing:5) {
            if !voiceInput.status.isEmpty {Text(voiceInput.status).font(.caption2).foregroundColor(.secondary)}
            HStack(spacing:8) {
                Button {
                    if voiceInput.listening || voiceInput.preparing {voiceInput.stop()}
                    else {mind.stopSpeech();Task{await voiceInput.start{input=$0}}}
                } label:{Image(systemName:voiceInput.listening ? "stop.circle.fill":"mic.circle").font(.title2)}
                    .disabled(mind.busy).accessibilityLabel(voiceInput.listening ? "停止录音":"离线语音输入")
                TextField("与"+mind.growth.name+"对话",text:$input).textFieldStyle(.roundedBorder).submitLabel(.send).onSubmit{submit()}
                Button(action:submit){Image(systemName:"arrow.up.circle.fill").font(.title)}.disabled(!canSend).accessibilityLabel("发送")
            }
            HStack {
                Toggle("朗读回复",isOn:Binding(get:{mind.growth.speakReplies == true},set:{mind.setSpeaking($0)})).font(.caption)
                Spacer()
                Menu {ForEach(AnswerMode.allCases,id:\.self){mode in Button(mode.label){mind.growth.answerMode=mode;mind.save()}}} label:{Label(mind.growth.answerMode.label,systemImage:"slider.horizontal.3")}.font(.caption).disabled(mind.busy)
                if mind.growth.messages.last?.role=="你",!mind.busy {
                    Button("重新发送"){if let last=mind.growth.messages.last{input=last.text}}.font(.caption)
                }
            }
        }.padding(.horizontal,12).padding(.vertical,8).background(.thinMaterial)
    }
    private var modelControls: some View {
        VStack(spacing:6) {
            if mind.enhancedAvailable {Button("加载增强模型 1.5B"){mind.useEnhancedModel()}.buttonStyle(.borderedProminent).disabled(mind.busy)}
            HStack {
                Button("轻量模型 0.5B"){mind.useBundledModel()}
                Button("导入模型"){importer=true}
                Button("模型设置"){selectedTab=3}
            }.font(.caption).buttonStyle(.bordered).disabled(mind.busy)
        }.padding(.horizontal).padding(.bottom,4)
    }
}
