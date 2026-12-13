# 知微 Zhiwei V1.0 — release acceptance

Status: source development only. No build or device verification is claimed.
The GitHub workflow must remain manual until release compilation is authorized.

## Release target
- arm64 iOS 15.5, TrollStore installation, no paid API.
- Official Qwen2.5 1.5B Q4_K_M plus 0.5B Q4_K_M fallback, both included in offline archive.
- Display name 知微; existing bundle ID com.genesis.localmind and storage paths stay unchanged for upgrade compatibility.
- Only one loaded model at a time. Preserve chat, approved knowledge and personality when switching.
- Public reference learning is explicit opt-in, foreground only, bounded; no arbitrary website execution.
- Personality/affect are simulations; knowledge retrieval and strategy revisions are not weight training.

## Build acceptance (not yet run)
1. Run all Tests/main.swift regression cases and fail on any assertion.
2. Compile C++ engine against pinned llama.cpp, and Swift app at iOS 15.5 deployment target.
3. Verify arm64 executable, bundle ID, minimum OS, microphone/speech permission strings.
4. Verify pinned official model downloads with SHA256; package both model files and licenses.
5. Verify IPA archive integrity, publish its SHA256. Preserve lightweight build as diagnostic fallback.
6. Do not call a failed or incomplete build a release.

## Device acceptance (requires actual compatible iPhone)
- Install with TrollStore, launch, load 1.5B; if it exceeds device resources, verify 0.5B fallback and restart recovery.
- Send multiple Chinese turns offline; verify useful replies, stop button, no uncontrolled repetition.
- Switch models, close/reopen, verify persistence of selection and personal data.
- Test fixed capability suite on both models and compare scores/time, not subjective intelligence claims.
- Import a small text PDF, UTF-8 TXT/MD, RTF; check excerpts, page/source labels and limits. A scan-only PDF should report no text.
- Opt into starter learning plan; verify actual source, summary, review, user approval, and a subsequent knowledge lookup. Disable automatic tasks and check low-power/thermal behavior.
- Confirm offline speech only if supported, deny mic/speech permission to test fallback.
- Export private backup, restore with explicit confirmation, verify previous data copy and disabled automation.
- Test memory search/delete, conversation search, copy, reuse of user prompts, per-reply ratings, conversation clear, navigation and small-screen layout.
- Verify the real SwiftUI core animations during work, static idle state, background/reduced-motion behavior, theme changes, app icon and upgraded display name.
- Verify default-name migration, preservation of custom names, old message IDs, pending strategy persistence and 12-step daily foreground quota.
- Confirm approved reference recall uses original source excerpts; batch approval requires explicit confirmation.
- Verify no new automatic CI run on source push.

## Known limits
1.5B memory behavior and speed, device-side speech availability, external encyclopedia access, UI and all new code remain unverified until build/device test. PDF OCR, EPUB/DOCX native import, autonomous model training, self-modification and true consciousness are not implemented.
