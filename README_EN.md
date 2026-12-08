<div align="center">

<img src="docs/app-icon.png" alt="VoicePointer" width="88" height="88">

# VoicePointer (咻)

A small macOS voice input app built around Trackpad and Magic Mouse gestures.  
3-finger press the Trackpad or 2-finger press Magic Mouse to speak, push forward to send, release in place to review, pull back to undo.  
Handy for daily vibe coding and chat without reaching for shortcuts, Enter, or Cmd+A/Delete.

[简体中文](README.md) · [English](README_EN.md)

[![macOS](https://img.shields.io/badge/macOS-14%2B%20Apple%20Silicon-000000?logo=apple&logoColor=white)](https://github.com/kenyupersonal-maker/voicepointer-oss/releases/tag/v0.5.106)
[![Swift 6](https://img.shields.io/badge/Swift%206-Native%20macOS-F05138?logo=swift&logoColor=white)](scripts/build-from-source.sh)
[![Release](https://img.shields.io/badge/Release-v0.5.106-34C759)](https://github.com/kenyupersonal-maker/voicepointer-oss/releases/tag/v0.5.106)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

<br>

<img src="docs/gesture-trackpad.gif" alt="Trackpad: 3-finger press to speak, slide up to send, release to review, slide down to undo" width="760">

<br>

<img src="docs/gesture-mouse.gif" alt="Magic Mouse: 2-finger press to speak, push mouse forward to send, release to review, pull back to undo" width="760">

</div>

---

## How It Works

When prompting Claude, Codex, Cursor, or ChatGPT all day, regular dictation shortcuts mean extra steps every single time: trigger a hotkey, wait for text, press Enter, or hit `Cmd+A` and `Delete` to try again.

VoicePointer uses the Trackpad or Magic Mouse your hand is already resting on. Works great on a MacBook with no mouse at all, and feels just as natural on a desk with a Magic Mouse.

| Device | Start Speaking | Push Up / Forward & Release | Release in Place | Pull Down / Back & Release |
| :--- | :--- | :--- | :--- | :--- |
| **Mac Trackpad** | **3-finger press** & hold | Insert text & **send immediately** | **Insert only** (check first) | **Undo** last sentence (twice to clear) |
| **Magic Mouse** | **2-finger press** & hold | **Push the whole mouse forward** & send | **Insert only** (check first) | **Pull the whole mouse back** & undo |

Want to read the text before sending? Release in place to check it, then press and push up silently to send. Your hand stays off the keyboard, and subtle trackpad haptics let you feel when you cross into Send or Cancel.

---

## Daily-Use Details

- **Pick your own speech engine (MIT open source, free)**:
  - **Local offline models (Apple Silicon MLX)**: Download and run **Qwen3-ASR (0.6B / 1.7B)** right on your Mac with no cloud upload.
  - **Your own online API**: Supports Groq, Alibaba Cloud DashScope, and OpenAI-compatible endpoints, plus a personal lexicon.
  - **Doubao IME**: Direct handoff if you already use Doubao on macOS.
- **Locked to the starting input field**: Binds to the starting AX text element so switching windows won't mis-send or delete text elsewhere. Tested with Claude, ChatGPT, Codex, WeChat, Slack, Telegram, and Electron/ProseMirror editors (including placeholder detection and swallowed-Return retries).
- **Keeps AirPods audio clean**: Uses the Mac's built-in microphone automatically when wearing Bluetooth headphones so your music won't drop into call mode.
- **Safe clipboard handling**: Off-main-thread 150ms-bounded clipboard snapshots prevent UI stalls on heavy items and restore your original clipboard right after paste.
- **Magic Mouse touch tuning**: Touch-density calibration prevents normal single-finger clicks from accidentally triggering voice input.

---

## Installation

> Requires an Apple Silicon Mac (M1 / M2 / M3 / M4) running macOS 14.0 or later.

1. Download `VoicePointer-0.5.106-macos-arm64.zip` from [**Releases · v0.5.106**](https://github.com/kenyupersonal-maker/voicepointer-oss/releases/tag/v0.5.106).
2. Unzip and move `VoicePointer.app` into `/Applications`.
3. Preview builds use a local certificate and are not notarized yet. If Gatekeeper blocks first launch, run this once in Terminal ([Apple Support](https://support.apple.com/en-us/102445)):
   ```sh
   xattr -cr /Applications/VoicePointer.app
   ```
4. Launch the app and grant **Accessibility**, **Input Monitoring**, and **Microphone** permissions in the setup guide.

---

## Build from Source

Requires an Apple Silicon Mac, macOS 14+, and Xcode Command Line Tools with Swift 6:

```sh
git clone https://github.com/kenyupersonal-maker/voicepointer-oss.git
cd voicepointer-oss
bash scripts/build-from-source.sh
```

The built bundle is written to `.cache/maintenance04-build/`. Source builds include the full gesture engine, UI, speech backends, and skins (without the bundled Python runtime for local MLX models; download the [Release zip](https://github.com/kenyupersonal-maker/voicepointer-oss/releases/tag/v0.5.106) if you want local models ready out of the box).

---

## Extra Skins

There are also 10+ swappable skins in settings (minimal disc, macOS 26 Liquid Glass, ink brush, voice line, ferrofluid, liquid metal, bubble, dot matrix, sand particles, plasma) if you feel like changing the look.

<details>
<summary>Preview skins</summary>

<br>

<div align="center">
<img src="docs/hero-demo.gif" alt="HUD skins gesture preview" width="760">
<br><br>
<img src="docs/skins-gallery.png" alt="HUD skins gallery" width="760">
</div>

</details>

---

## Support

If it makes talking to your Mac easier, feel free to leave a **Star** or buy me a coffee:

- [PayPal](https://paypal.me/KenYu8171)
- Or scan via Alipay:

<img src="docs/alipay.png" alt="Alipay QR code" width="184">

---

## License

Source code is under the [MIT License](LICENSE). Third-party components and models follow their respective licenses in [NOTICE](NOTICE).
