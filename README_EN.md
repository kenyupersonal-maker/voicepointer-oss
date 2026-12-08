<div align="center">

<img src="docs/app-icon.png" alt="VoicePointer" width="96" height="96">

# VoicePointer (咻)

**A gesture-driven native macOS voice input disc built with Swift 6 & Metal.**  
Hold to speak. Release to review. Swipe up to send. Swipe down to undo.

[简体中文](README.md) · [English](README_EN.md)

[![macOS](https://img.shields.io/badge/macOS-14%2B%20Apple%20Silicon-000000?logo=apple&logoColor=white)](https://github.com/kenyupersonal-maker/voicepointer-oss/releases/tag/v0.5.106)
[![Swift 6 + Metal](https://img.shields.io/badge/Swift%206-Metal%20HUD-F05138?logo=swift&logoColor=white)](scripts/build-from-source.sh)
[![Release](https://img.shields.io/badge/Release-v0.5.106-34C759)](https://github.com/kenyupersonal-maker/voicepointer-oss/releases/tag/v0.5.106)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

<br>

<img src="docs/hero-demo.gif" alt="VoicePointer live gesture and Metal shader HUD demo" width="840">

</div>

---

## Why VoicePointer?

Voice dictation on macOS usually means juggling global hotkeys, checking where focus went, pressing Enter manually, or hitting `Cmd+A` + `Delete` when you want to redo a sentence.

**VoicePointer** turns dictation into a single fluid Trackpad / Magic Mouse gesture right under your cursor — speak, review, send, or undo without touching the keyboard.

### Three-Direction Gesture Flow

| Gesture | Action | Best for |
| :--- | :--- | :--- |
| **Hold & speak, release in place** | Inserts transcript into the active input field without sending | Reviewing text or editing before sending |
| **Hold & speak, swipe up** | Inserts text and immediately sends (or swipe up silently after reviewing) | Chat apps & AI prompt composers |
| **Hold & swipe down** | Undoes the last dictation; swipe down twice to clear the composer | Instant redo with zero keyboard gymnastics |

---

## Highlights

- **Native Swift 6 + Metal Shader HUD**: Lightweight menu-bar app with **10+ real-time GPU shader & Liquid Glass skins** (Ink, VoiceLine, Ferrofluid, Liquid Metal, Bubble, Dot Matrix, Sand Particles, Plasma, Astra, Black Hole, and macOS 26 Liquid Glass discs) reacting live to voice amplitude, swipe direction, and Trackpad haptics.
- **Flexible Speech Backends**:
  - **Local Offline ASR (Apple Silicon MLX)**: Download and run **Qwen3-ASR (0.6B / 1.7B)** directly on-device for zero-cloud privacy.
  - **Online APIs (BYOK)**: Alibaba Cloud DashScope, Groq, and OpenAI-compatible endpoints, with a personal lexicon & correction memory.
  - **Doubao IME Integration**: Seamless handoff for macOS users who prefer Doubao's voice input engine.
- **Target-Locked Delivery & Non-Blocking Clipboard**:
  - Locks onto the starting AX input element so accidental focus changes never send or delete text in the wrong window.
  - Battle-tested across Claude, ChatGPT, Codex, WeChat, Slack, Telegram, and Electron/ProseMirror rich-text composers (including empty-placeholder recognition and swallowed-Return retry).
  - Off-main-thread bounded clipboard snapshotting (150ms timeout) preserves and restores your clipboard without ever stalling the UI on lazy or large pasteboard providers.

<div align="center">
<img src="docs/skins-gallery.png" alt="VoicePointer Metal HUD skins gallery" width="840">
</div>

---

## Installation

> **Requirements**: Apple Silicon Mac (M1/M2/M3/M4), macOS 14.0 or later (Liquid Glass skins require macOS 26+).

1. Download `VoicePointer-0.5.106-macos-arm64.zip` from [**Releases · v0.5.106**](https://github.com/kenyupersonal-maker/voicepointer-oss/releases/tag/v0.5.106).
2. Unzip and move `VoicePointer.app` to `/Applications`.
3. Preview builds are signed with a local certificate and not yet Apple-notarized. If Gatekeeper blocks first launch, clear the quarantine attribute once in Terminal ([Apple Support](https://support.apple.com/en-us/102445)):
   ```sh
   xattr -cr /Applications/VoicePointer.app
   ```
4. Launch VoicePointer and follow the onboarding checklist to grant **Accessibility**, **Input Monitoring**, and **Microphone** permissions.

---

## Build from Source

Requires an Apple Silicon Mac, macOS 14+, and Xcode Command Line Tools with Swift 6:

```sh
git clone https://github.com/kenyupersonal-maker/voicepointer-oss.git
cd voicepointer-oss
bash scripts/build-from-source.sh
```

The built bundle is written to `.cache/maintenance04-build/`. Source builds include the full UI, gesture engine, Metal skins, and speech backends (excluding the bundled Python runtime used for local MLX models — download the [Release zip](https://github.com/kenyupersonal-maker/voicepointer-oss/releases/tag/v0.5.106) for the all-in-one bundle).

---

## Support

If VoicePointer makes daily dictation faster and more enjoyable, consider leaving a **Star** or supporting development:

- [Support via PayPal](https://paypal.me/KenYu8171)
- Or scan via Alipay:

<img src="docs/alipay.png" alt="Alipay QR code" width="184">

---

## License

Source code is licensed under the [MIT License](LICENSE). Third-party components and models follow their respective licenses in [NOTICE](NOTICE).
