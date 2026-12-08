<div align="center">

<img src="docs/app-icon.png" alt="VoicePointer" width="88" height="88">

# VoicePointer (咻)

**Zero-friction macOS gesture voice input — built for Vibe Coding & daily AI chat.**  
Whether on a **Magic Mouse** at your desk or a **MacBook Trackpad** with no mouse at all:  
**no typing, no hotkeys, no hitting Enter, no Cmd+A/Delete.**  
Press to speak — **push forward to send, release in place to review, pull back to undo.**

[简体中文](README.md) · [English](README_EN.md)

[![macOS](https://img.shields.io/badge/macOS-14%2B%20Apple%20Silicon-000000?logo=apple&logoColor=white)](https://github.com/kenyupersonal-maker/voicepointer-oss/releases/tag/v0.5.106)
[![Swift 6](https://img.shields.io/badge/Swift%206-Native%20macOS-F05138?logo=swift&logoColor=white)](scripts/build-from-source.sh)
[![Release](https://img.shields.io/badge/Release-v0.5.106-34C759)](https://github.com/kenyupersonal-maker/voicepointer-oss/releases/tag/v0.5.106)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

<br>

<img src="docs/gesture-trackpad.gif" alt="Trackpad: three-finger press to speak, slide up to send, release to keep, slide down to undo" width="760">

<br>

<img src="docs/gesture-mouse.gif" alt="Magic Mouse: two-finger press to speak, push mouse forward to send, release to keep, pull back to undo" width="760">

</div>

---

## Why It Feels Effortless — On Both Magic Mouse and Trackpad

With Vibe Coding (Claude Code, Cursor, Codex, ChatGPT, agent workflows), most of your day is spent prompting AI rather than typing syntax by hand.

Yet almost every macOS dictation tool keeps the same clunky keyboard loop: **press hotkey → speak → wait for text → check focus → hit Enter → hit `Cmd+A` + `Delete` to redo**.

**VoicePointer** collapses **speak → review → send → undo → clear** into one natural gesture on the device your hand is already resting on — cutting out keyboard trips completely:

- **At your desk with Magic Mouse**: 2-finger press to speak, push the whole mouse forward to send, pull back to undo — one mouse gesture handles everything.
- **On a MacBook with no mouse**: 3-finger press the Trackpad to speak, slide up to send, slide down to undo — effortless anywhere.

| Device | Start Speaking | Push Up / Forward & Release | Release in Place | Pull Down / Back & Release |
| :--- | :--- | :--- | :--- | :--- |
| **Mac Trackpad** | **3-finger press** & hold | Insert text & **send immediately** | **Insert only** (review first) | **Undo** last dictation (swipe twice to clear) |
| **Magic Mouse** | **2-finger press** & hold | **Push the whole mouse forward** & send | **Insert only** (review first) | **Pull the whole mouse back** & undo |

- **Two-step send supported**: Release in place to check the text first; once it looks right, press and push up silently to send — **still zero keyboard strokes**.
- **Tactile haptic confirmation**: Crisp trackpad haptics confirm when you cross into Send or Cancel so you can operate eyes-free.

---

## Built for Real Daily Use

- **Your choice of speech engine (MIT open source, no subscription)**:
  - **Local Offline ASR (Apple Silicon MLX)**: Download and run **Qwen3-ASR (0.6B / 1.7B)** directly on-device with zero cloud dependency.
  - **BYOK Online APIs**: Plug in your own Groq, Alibaba Cloud DashScope, or OpenAI-compatible key, plus a personal lexicon & correction memory.
  - **Doubao IME**: Seamless handoff if you use Doubao's voice input on macOS.
- **Target-locked delivery**: Locks onto the starting macOS Accessibility element so focus changes never send or delete text in the wrong window. Tested across Claude, ChatGPT, Codex, WeChat, Slack, Telegram, and Electron / ProseMirror composers (including placeholder detection & swallowed-Return retry).
- **No Bluetooth audio degradation**: When wearing AirPods or Bluetooth headphones, automatically uses your Mac's built-in microphone so your music never drops into low-bitrate call mode.
- **Non-blocking clipboard preservation**: Off-main-thread 150ms-bounded clipboard snapshotting prevents UI freezes on heavy/lazy pasteboard items and cleanly restores your clipboard after paste.
- **Magic Mouse touch tuning**: Built-in touch density calibration cleanly separates normal single-finger clicks from two-finger voice presses.

---

## Installation

> **Requirements**: Apple Silicon Mac (M1 / M2 / M3 / M4), macOS 14.0 or later.

1. Download `VoicePointer-0.5.106-macos-arm64.zip` from [**Releases · v0.5.106**](https://github.com/kenyupersonal-maker/voicepointer-oss/releases/tag/v0.5.106).
2. Unzip and drag `VoicePointer.app` into `/Applications`.
3. Preview builds use a local signing certificate and are not yet Apple-notarized. If macOS Gatekeeper blocks first launch, clear quarantine once in Terminal ([Apple Support](https://support.apple.com/en-us/102445)):
   ```sh
   xattr -cr /Applications/VoicePointer.app
   ```
4. Launch VoicePointer and follow the guided onboarding to grant **Accessibility**, **Input Monitoring**, and **Microphone** permissions.

---

## Build from Source

Requires an Apple Silicon Mac, macOS 14+, and Xcode Command Line Tools with Swift 6:

```sh
git clone https://github.com/kenyupersonal-maker/voicepointer-oss.git
cd voicepointer-oss
bash scripts/build-from-source.sh
```

The built bundle is output to `.cache/maintenance04-build/`. Source builds include the complete gesture engine, UI, speech backends, and skins (excluding the bundled Python runtime for local MLX models — grab the [Release zip](https://github.com/kenyupersonal-maker/voicepointer-oss/releases/tag/v0.5.106) for the ready-to-run bundle).

---

## Bonus: 10+ Swappable HUD Skins

Interaction comes first, and as a bonus VoicePointer ships with 10+ native Metal shader & Liquid Glass skins (Minimal Mini Disc, Liquid Glass, Sumi-e Ink, VoiceLine, Ferrofluid, Liquid Metal, Bubble, Dot Matrix, Sand Particles, Plasma) that respond live to voice amplitude and swipe direction.

<details>
<summary>Preview HUD skins (click to expand)</summary>

<br>

<div align="center">
<img src="docs/hero-demo.gif" alt="Live Metal HUD skins reacting to gestures" width="760">
<br><br>
<img src="docs/skins-gallery.png" alt="Metal HUD skins gallery" width="760">
</div>

</details>

---

## Support

If VoicePointer makes talking to your Mac genuinely effortless, consider leaving a **Star** or buying the author a coffee:

- [Support via PayPal](https://paypal.me/KenYu8171)
- Or scan via Alipay:

<img src="docs/alipay.png" alt="Alipay QR code" width="184">

---

## License

Source code is licensed under the [MIT License](LICENSE). Third-party components and models follow their respective licenses in [NOTICE](NOTICE).
