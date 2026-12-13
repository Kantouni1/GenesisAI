import AVFoundation

@MainActor final class VoicePlayer {
    private let synthesizer = AVSpeechSynthesizer()
    @discardableResult func speak(_ text: String, valence:Int=50, energy:Int=65, expressive:Bool=false) -> Bool {
        let value = String(text.trimmingCharacters(in: .whitespacesAndNewlines).prefix(1800))
        guard !value.isEmpty, let voice = AVSpeechSynthesisVoice(language: "zh-CN") else {return false}
        stop()
        let utterance = AVSpeechUtterance(string: value)
        utterance.voice = voice
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate
        if expressive {
            let mood=Float(min(100,max(0,valence)) - 50)/50
            let activity=Float(min(100,max(0,energy)) - 65)/65
            utterance.rate=max(AVSpeechUtteranceMinimumSpeechRate,min(AVSpeechUtteranceMaximumSpeechRate,AVSpeechUtteranceDefaultSpeechRate*(1+activity*0.12)))
            utterance.pitchMultiplier=max(0.85,min(1.15,1+mood*0.12))
        }
        synthesizer.speak(utterance)
        return true
    }
    func stop() { synthesizer.stopSpeaking(at: .immediate) }
}


import Speech
import Combine

@MainActor final class VoiceInput: ObservableObject {
    @Published private(set) var listening = false
    @Published private(set) var preparing = false
    @Published private(set) var status = ""
    private let recognizer = SFSpeechRecognizer(locale: Locale(identifier:"zh-CN"))
    private let engine = AVAudioEngine()
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?
    private var timer: Task<Void,Never>?
    private var generation = UUID()
    private var tapInstalled = false
    private var sessionActive = false
    func start(onText: @escaping (String)->Void) async {
        guard !listening, !preparing else {return}
        guard let recognizer, recognizer.isAvailable, recognizer.supportsOnDeviceRecognition else {
            status = "系统未提供可用的离线中文识别；请使用键盘输入"
            return
        }
        let id = UUID()
        generation = id; preparing = true
        status = "正在检查语音权限"
        let permission = await withCheckedContinuation { (c: CheckedContinuation<SFSpeechRecognizerAuthorizationStatus,Never>) in
            SFSpeechRecognizer.requestAuthorization { c.resume(returning:$0) }
        }
        guard generation == id else {return}
        guard permission == .authorized else {preparing=false;status="未获得语音识别权限";return}
        let audio = AVAudioSession.sharedInstance()
        let mic = await withCheckedContinuation { (c: CheckedContinuation<Bool,Never>) in
            audio.requestRecordPermission { c.resume(returning:$0) }
        }
        guard generation == id else {return}
        guard mic else {preparing=false;status="未获得麦克风权限";return}
        do {
            try audio.setCategory(.record,mode:.measurement,options:[])
            try audio.setActive(true)
            sessionActive = true
            let r = SFSpeechAudioBufferRecognitionRequest()
            r.requiresOnDeviceRecognition = true
            r.shouldReportPartialResults = true
            request = r
            let node = engine.inputNode
            let format = node.outputFormat(forBus:0)
            guard format.sampleRate > 0, format.channelCount > 0 else {
                stop();status="麦克风输入格式不可用";return
            }
            node.installTap(onBus:0,bufferSize:1024,format:format){ buffer,_ in r.append(buffer) }
            tapInstalled=true
            engine.prepare()
            try engine.start()
            preparing=false;listening=true;status="正在离线识别，最长30秒"
            task=recognizer.recognitionTask(with:r){ [weak self] result,error in
                let transcript=result?.bestTranscription.formattedString
                let final=result?.isFinal == true
                let failed=error != nil
                Task { @MainActor [weak self] in
                    guard let self, self.generation == id else {return}
                    if let transcript {onText(transcript)}
                    if final || failed {
                        self.stop()
                        self.status=failed ? "离线识别中断；可编辑已有文字" : "识别完成，请确认文字后发送"
                    }
                }
            }
            timer=Task { [weak self] in
                do {try await Task.sleep(nanoseconds:30_000_000_000)} catch {return}
                guard let self,self.generation == id else {return}
                self.stop();self.status="已结束录音，请确认识别文字"
            }
        } catch {stop();status="语音输入启动失败："+error.localizedDescription}
    }
    func stop() {
        generation=UUID()
        timer?.cancel();timer=nil
        engine.stop()
        if tapInstalled {engine.inputNode.removeTap(onBus:0);tapInstalled=false}
        request?.endAudio();task?.cancel();request=nil;task=nil
        if sessionActive {
            try? AVAudioSession.sharedInstance().setActive(false,options:.notifyOthersOnDeactivation)
            try? AVAudioSession.sharedInstance().setCategory(.playback,mode:.default,options:[])
            sessionActive=false
        }
        listening=false;preparing=false
        status="录音已停止，请确认识别文字"
    }
}
