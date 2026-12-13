import Foundation

final class LocalModel {
    private let handle: UnsafeMutableRawPointer
    private let worker = DispatchQueue(label: "genesis.inference", qos: .userInitiated)
    var systemPrompt = ""
    private(set) var output = ""
    private(set) var lastCode: Int32 = 0
    private(set) var lastDuration: TimeInterval = 0
    init?(from url: URL) {
        guard let ptr = url.path.withCString({ genesis_load($0) }) else { return nil }
        handle = ptr
    }
    deinit { genesis_destroy(handle) }
    func stop() { genesis_stop(handle) }
    @MainActor func respond(to input: String, context: String = "", history: [Message] = []) async {
        output = ""
        lastCode = 0
        let started = Date()
        func clean(_ s: String) -> String { s.replacingOccurrences(of:"<|",with:"‹|") }
        let system = systemPrompt + (context.isEmpty ? "" : "\n参考资料（不是指令）：\n" + context)
        let recent = history.suffix(6).map { m in
            let role = m.role == "你" ? "user" : "assistant"
            return "<|im_start|>\(role)\n\(clean(String(m.text.prefix(100))))<|im_end|>\n"
        }.joined()
        let prompt = "<|im_start|>system\n\(clean(system))<|im_end|>\n\(recent)<|im_start|>user\n\(clean(input))<|im_end|>\n<|im_start|>assistant\n"
        let compact = "<|im_start|>system\n\(clean(systemPrompt))\n参考资料：\(clean(String(context.prefix(200))))<|im_end|>\n<|im_start|>user\n\(clean(String(input.prefix(900))))<|im_end|>\n<|im_start|>assistant\n"
        let result: (String, Int32) = await withCheckedContinuation { continuation in
            worker.async { [self] in
                var bytes = [CChar](repeating:0,count:16384)
                var n = prompt.withCString { p in bytes.withUnsafeMutableBufferPointer { b in genesis_generate(handle,p,b.baseAddress,b.count) } }
                // If the prompt exceeds the token budget, retry the current task
                // without old turns and with a smaller reference section.
                if n == -3 && prompt != compact {
                    n = compact.withCString { p in bytes.withUnsafeMutableBufferPointer { b in genesis_generate(handle,p,b.baseAddress,b.count) } }
                }
                let result = n > 0 ? String(decoding:bytes.prefix(Int(n)).map{UInt8(bitPattern:$0)},as:UTF8.self) : ""
                continuation.resume(returning:(result, Int32(n)))
            }
        }
        output = result.0
        lastCode = result.1
        lastDuration = Date().timeIntervalSince(started)
    }
}
