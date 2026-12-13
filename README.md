# 初生 Genesis AI 0.5 — iOS 15.5

目标 iOS 15.5 / arm64 / iPhone X。独立本地 AI App，不需要系统注入、不需要付费 API。包含聊天、长期记忆、模拟人格和情绪、资料学习、自检、用户批准的策略更新和中文语音朗读。

## 构建与安装
在 GitHub Actions 中运行 Build Genesis iOS 15.5（main 推送时也会触发）。成功后下载 GenesisAI-iOS15.5-unsigned artifact，解压获取 GenesisAI-unsigned.ipa 和 SHA256.txt。IPA 未签名，需要兼容的签名安装工具。构建是否成功以 Actions 实际日志为准。公开仓库的构建额度和费用遵循 GitHub 政策。

本地 Mac 构建需 Xcode、cmake、xcodegen，执行 bash build-ipa.sh。脚本使用 llama.cpp b5046 CPU-only 静态库。

## 模型
下载 Qwen2.5-0.5B-Instruct Q4_K_M GGUF：
https://huggingface.co/Qwen/Qwen2.5-0.5B-Instruct-GGUF
在 App 中导入 GGUF。模型权重不包含在仓库中。下载后可离线推理。

## 测试与限制
核心逻辑测试在 CI 中执行。尚未确认 Apple SDK 编译、设备推理、语音和签名。情绪人格是模拟状态；学习是本地记忆和用户批准的策略更新，不是权重训练。无后台无限运行、权限扩展或自主执行外部命令。用户可停止推理、关闭自动学习并回退策略。AI 自检不代表事实独立核实。

依赖 llama.cpp MIT 许可证；模型许可证见模型卡。
