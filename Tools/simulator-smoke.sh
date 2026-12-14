#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .build simulator-results
# Separate simulator-only build; the released iphoneos IPA is untouched.
arch="$(uname -m)"
case "$arch" in arm64|x86_64) ;; *) echo "Unsupported simulator host $arch"; exit 1;; esac
for attempt in 1 2 3; do
  if [ -d .build/llama/.git ]; then break; fi
  rm -rf .build/llama
  git clone --depth 1 --branch b5046 https://github.com/ggml-org/llama.cpp.git .build/llama && break
  sleep 5
done
test -d .build/llama/.git
cmake -S .build/llama -B .build/simulator-engine -G Xcode \
 -DCMAKE_SYSTEM_NAME=iOS -DCMAKE_OSX_SYSROOT=iphonesimulator -DCMAKE_OSX_ARCHITECTURES="$arch" \
 -DCMAKE_OSX_DEPLOYMENT_TARGET=15.5 -DCMAKE_XCODE_ATTRIBUTE_CODE_SIGNING_ALLOWED=NO \
 -DBUILD_SHARED_LIBS=OFF -DGGML_METAL=OFF -DGGML_ACCELERATE=ON -DGGML_BLAS=OFF -DGGML_OPENMP=OFF -DGGML_NATIVE=OFF \
 -DLLAMA_BUILD_TESTS=OFF -DLLAMA_BUILD_EXAMPLES=OFF -DLLAMA_BUILD_SERVER=OFF -DLLAMA_BUILD_COMMON=OFF
cmake --build .build/simulator-engine --config Release --target llama
mkdir -p Vendor/include
cp .build/llama/include/*.h .build/llama/ggml/include/*.h Vendor/include/
find .build/simulator-engine -name '*.a' -print > .build/sim-libraries.txt
test -s .build/sim-libraries.txt
xcrun libtool -static -o Vendor/libgenesisllama.a -filelist .build/sim-libraries.txt
python3 Tools/make_icon.py
# Inject a test harness into this disposable CI checkout only. The app uses
# its real Mind, model, data store and UI. No fabricated replies or screenshots.
python3 - <<'PY'
from pathlib import Path
p=Path("App/GenesisApp.swift")
s=p.read_text()
marker='.task {mind.restoreModel()}'
assert s.count(marker)==1
s=s.replace(marker,'.task {mind.restoreModel(); if ProcessInfo.processInfo.arguments.contains("--simulator-smoke"), !simulatorSmokeStarted {simulatorSmokeStarted=true; Task { @MainActor in await runSimulatorSmoke() }}}')
anchor='struct Home: View {'
assert s.count(anchor)==1
s=s.replace(anchor,anchor+'''
    @State private var simulatorSmokeStarted=false
    private func runSimulatorSmoke() async {
        let dir=FileManager.default.urls(for:.documentDirectory,in:.userDomainMask)[0]
        let stage=dir.appendingPathComponent("simulator-stage.txt")
        let next=dir.appendingPathComponent("simulator-next.txt")
        let trace=dir.appendingPathComponent("simulator-trace.txt")
        func report(_ value:String) {
            do {
                try value.write(to:stage,atomically:true,encoding:.utf8)
                let previous=(try? String(contentsOf:trace,encoding:.utf8)) ?? ""
                try (previous+Date().description+" "+value+"\\n").write(to:trace,atomically:true,encoding:.utf8)
            } catch {print("Simulator smoke report error: "+error.localizedDescription)}
        }
        func waitForCapture(_ name:String) async -> Bool {
            report(name)
            let deadline=Date().addingTimeInterval(300)
            while Date()<deadline && !Task.isCancelled {
                if (try? String(contentsOf:next,encoding:.utf8)) == name {report("captured:"+name);return true}
                do {try await Task.sleep(nanoseconds:500_000_000)} catch {break}
            }
            report("FAIL: screenshot acknowledgement timed out: "+name)
            return false
        }
        report("loading")
        for _ in 0..<900 {
            if mind.ready && !mind.busy {break}
            try? await Task.sleep(nanoseconds:200_000_000)
        }
        guard mind.ready && !mind.busy else {report("FAIL: model did not load: "+mind.status);return}
        selectedTab=0
        guard await waitForCapture("01-home") else{return}
        report("testing-local-calculator")
        await mind.send("计算：(12+8)×3")
        guard mind.growth.messages.last?.text == "本地计算结果：60" else {report("FAIL: calculator result");return}
        guard await waitForCapture("03-calculator") else{return}
        selectedTab=1
        guard await waitForCapture("04-growth") else{return}
        selectedTab=2
        guard await waitForCapture("05-knowledge") else{return}
        selectedTab=3
        guard await waitForCapture("06-settings") else{return}
        selectedTab=0
        mind.growth.answerMode = .quick
        report("testing-model-reply:"+mind.activeModel)
        let started=Date()
        let before=mind.growth.messages.count
        await mind.send("你好，请用一句中文介绍你自己。")
        guard mind.status == "本地推理完成",mind.growth.messages.count == before+2,let reply=mind.growth.messages.last,reply.role != "你",!reply.text.isEmpty else {report("FAIL: no model reply: "+mind.status);return}
        let elapsed=Date().timeIntervalSince(started)
        let sentenceMarks=reply.text.filter{"。！？!?".contains($0)}.count
        let evidence=["model="+mind.activeModel,"elapsed_seconds="+String(format:"%.2f",elapsed),"reply_characters="+String(reply.text.count),"sentence_marks="+String(sentenceMarks),"reply="+reply.text,mind.diagnosticText].joined(separator:"\\n")
        try? evidence.write(to:dir.appendingPathComponent("simulator-metrics.txt"),atomically:true,encoding:.utf8)
        report("model-reply-completed:"+String(format:"%.2f",elapsed))
        guard await waitForCapture("02-model-reply") else{return}
        report("PASS: loaded model, nonempty generated reply, exact calculator result, navigation")
    }
''')
p.write_text(s)
PY
xcodegen generate
xcodebuild -project GenesisAI.xcodeproj -scheme GenesisAI -configuration Release \
 -sdk iphonesimulator -destination 'generic/platform=iOS Simulator' \
 -derivedDataPath "$PWD/.build/simulator-app" ARCHS="$arch" ONLY_ACTIVE_ARCH=NO \
 CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO IPHONEOS_DEPLOYMENT_TARGET=15.5 build
app="$PWD/.build/simulator-app/Build/Products/Release-iphonesimulator/GenesisAI.app"
test -f "$app/GenesisAI"
xcrun lipo "$app/GenesisAI" -verify_arch "$arch"
base=https://huggingface.co/Qwen/Qwen2.5-1.5B-Instruct-GGUF/resolve/dd26da440ef0330c47919d1ecae0966d24022222
curl --fail --location --retry 3 --connect-timeout 30 --max-time 900 "$base/qwen2.5-1.5b-instruct-q4_k_m.gguf" -o "$app/genesis-enhanced.gguf"
echo "6a1a2eb6d15622bf3c96857206351ba97e1af16c30d7a74ee38970e434e9407e  $app/genesis-enhanced.gguf" | shasum -a 256 -c -
base=https://huggingface.co/Qwen/Qwen2.5-0.5B-Instruct-GGUF/resolve/df5bf01389a39c743ab467d734bf501681e041c5
curl --fail --location --retry 3 --connect-timeout 30 --max-time 600 "$base/qwen2.5-0.5b-instruct-q4_k_m.gguf" -o "$app/genesis-model.gguf"
echo "74a4da8c9fdbcd15bd1f6d01d621410d31c6fc00986f5eb687824e7b93d7a9db  $app/genesis-model.gguf" | shasum -a 256 -c -
xcrun simctl list devices available -j > simulator-results/devices.json
udid="$(python3 - <<'PY'
import json
j=json.load(open("simulator-results/devices.json"))
for runtime,devices in sorted(j["devices"].items(),reverse=True):
    phones=[d for d in devices if d.get("isAvailable",True) and d["name"].startswith("iPhone")]
    if phones:
        preferred=next((d for d in phones if d["name"] in ("iPhone 16","iPhone 15")),phones[0])
        print(preferred["udid"])
        break
else: raise SystemExit("No available iPhone simulator runtime")
PY
)"
echo "Simulator UDID: $udid" | tee simulator-results/run.txt
xcrun simctl boot "$udid" || true
xcrun simctl bootstatus "$udid" -b
xcrun simctl ui "$udid" appearance dark
xcrun simctl status_bar "$udid" override --time "9:41" --dataNetwork wifi --wifiMode active --wifiBars 3 --cellularMode active --cellularBars 4 --batteryState discharging --batteryLevel 100 || true
xcrun simctl install "$udid" "$app"
xcrun simctl launch "$udid" com.genesis.localmind --simulator-smoke | tee -a simulator-results/run.txt
data="$(xcrun simctl get_app_container "$udid" com.genesis.localmind data)"
stage="$data/Documents/simulator-stage.txt"
next="$data/Documents/simulator-next.txt"
mkdir -p "$data/Documents"
trap 'cp "$data/Documents/simulator-metrics.txt" simulator-results/metrics.txt 2>/dev/null || true; cp "$data/Documents/simulator-trace.txt" simulator-results/trace.txt 2>/dev/null || true; cp "$stage" simulator-results/last-stage.txt 2>/dev/null || true' EXIT
for name in 01-home 03-calculator 04-growth 05-knowledge 06-settings 02-model-reply; do
  found=0
  for i in $(seq 1 300); do
    current="$(cat "$stage" 2>/dev/null || true)"
    case "$current" in FAIL:*) echo "$current" | tee -a simulator-results/run.txt; exit 1;; esac
    if [ "$current" = "$name" ]; then found=1; break; fi
    sleep 2
  done
  if [ "$found" != 1 ]; then
    echo "Timed out on $name; last stage $current" | tee -a simulator-results/run.txt
    xcrun simctl io "$udid" screenshot simulator-results/timeout.png || true
    exit 1
  fi
  sleep 2
  xcrun simctl io "$udid" screenshot "simulator-results/$name.png"
  printf '%s' "$name" > "$next.tmp"
  mv "$next.tmp" "$next"
  echo "Acknowledged screenshot $name at $(date -u)" | tee -a simulator-results/run.txt
done
for i in $(seq 1 60); do
  current="$(cat "$stage" 2>/dev/null || true)"
  case "$current" in PASS:*) break;; FAIL:*) echo "$current"; exit 1;; esac
  sleep 2
done
cat "$stage" | tee -a simulator-results/run.txt
grep -q '^PASS:' "$stage"
# Actual stored smoke-test conversation; fresh simulator, no user data.
if [ -f "$data/Library/Application Support/GenesisAI/mind.json" ]; then
  python3 - "$data/Library/Application Support/GenesisAI/mind.json" <<'PY'
import json,sys
g=json.load(open(sys.argv[1]))
with open("simulator-results/messages.json","w") as f:
    json.dump(g.get("messages",[]),f,ensure_ascii=False,indent=2)
PY
fi
