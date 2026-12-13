# 知微 Zhiwei V1.0 — release acceptance

Status: V1.0 feature scope frozen; final source changes submitted. No successful release build or device verification is claimed. The approved icon binary is still a release blocker.
Final release preparation is authorized. The workflow accepts a manual dispatch or a push to main changing only the approved icon path trigger; ordinary source changes do not trigger a build.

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
- Test the eight-case fixed capability suite on both models and compare scores/time, not subjective intelligence claims. Verify candidate strategy trials do not change the current strategy without approval.
- Test real streamed replies, interruption, UTF-8 boundaries, and local calculator, note and agenda commands with no model loaded. Verify planning only returns advice.
- Test memory suggestion confirmation, image/PDF OCR bounds, local tool data persistence, simulated speech prosody, selectable conversation style, and distinct-source comparison.
- Test the knowledge graph using only approved records, interactive node selection, model unload/reload, storage failure messages and iOS memory-warning behavior.
- Verify purple-blue crystal state animation and that reduced motion, background, low power and serious thermal conditions stop animation.
- Import a small text PDF, UTF-8 TXT/MD, RTF; check excerpts, page/source labels and limits. Scan-only PDF and image imports should use bounded device-side OCR; verify results against the original and report unreadable text accurately.
- Opt into starter learning plan; verify actual source, summary, review, user approval, and a subsequent knowledge lookup. Disable automatic tasks and check low-power/thermal behavior.
- Confirm offline speech only if supported, deny mic/speech permission to test fallback.
- Export private backup, restore with explicit confirmation, verify previous data copy and disabled automation.
- Test memory search/delete, conversation search, copy, reuse of user prompts, per-reply ratings, conversation clear, navigation and small-screen layout.
- Verify the real SwiftUI core animations during work, static idle state, background/reduced-motion behavior, theme changes, app icon and upgraded display name.
- Verify default-name migration, preservation of custom names, old message IDs, pending strategy persistence and 12-step daily foreground quota.
- Confirm approved reference recall uses original source excerpts; batch approval requires explicit confirmation.
- Verify ordinary source-only pushes do not trigger CI; approved icon arrival is the sole automatic path trigger.

## Blocking release resource
The selected Tools/zhiwei-icon.png must be present and match SHA256 `4586257fb251fab89de8780472f8a470f36ee65929f78284dd2e4a41686e8c13` before running the manual workflow. Do not substitute the previous icon. The approved 1024×1024 RGB resource was prepared separately; it is not yet present in the repository. Uploading that exact file to Tools/zhiwei-icon.png on main triggers the final release workflow automatically. A manual dispatch remains available for retries. Publish only verified artifacts from a successful run.

## Known limits
1.5B memory behavior and speed, device-side speech availability, external encyclopedia access, UI and all new code remain unverified until build/device test. General visual understanding, EPUB/DOCX native import, autonomous model training, self-modification and true consciousness are not implemented.
