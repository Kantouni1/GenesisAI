import AVFoundation

@MainActor final class VoicePlayer {
    private let synthesizer = AVSpeechSynthesizer()
    @discardableResult func speak(_ text: String) -> Bool {
        let value = String(text.trimmingCharacters(in: .whitespacesAndNewlines).prefix(1800))
        guard !value.isEmpty, let voice = AVSpeechSynthesisVoice(language: "zh-CN") else {return false}
        stop()
        let utterance = AVSpeechUtterance(string: value)
        utterance.voice = voice
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate
        synthesizer.speak(utterance)
        return true
    }
    func stop() { synthesizer.stopSpeaking(at: .immediate) }
}
