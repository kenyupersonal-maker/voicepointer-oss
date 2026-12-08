<div align="center">

<img src="docs/app-icon.png" alt="咻 · VoicePointer" width="88" height="88">

# 咻 · VoicePointer

**为 Vibe Coding 和高频 AI 对话而生的 macOS 手势语音输入。**  
不管是在桌面用 **Magic Mouse**，还是拿着 MacBook 不带鼠标直接用**触控板**——  
**打字、按快捷键、敲回车、删错字，全都省掉。**  
按住说话，手指不松：**往前推直接发送，原地松手留字，往回拉一键撤回**，零操作压力。

[简体中文](README.md) · [English](README_EN.md)

[![macOS](https://img.shields.io/badge/macOS-14%2B%20Apple%20Silicon-000000?logo=apple&logoColor=white)](https://github.com/kenyupersonal-maker/voicepointer-oss/releases/tag/v0.5.106)
[![Swift 6](https://img.shields.io/badge/Swift%206-Native%20macOS-F05138?logo=swift&logoColor=white)](scripts/build-from-source.sh)
[![Release](https://img.shields.io/badge/Release-v0.5.106-34C759)](https://github.com/kenyupersonal-maker/voicepointer-oss/releases/tag/v0.5.106)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

<br>

<img src="docs/gesture-trackpad.gif" alt="触控板：三指按压说话，上推发送、原地留字、下滑撤回" width="760">

<br>

<img src="docs/gesture-mouse.gif" alt="妙控鼠标：双指按压说话，往前推发送、原地留字、往回拉撤回" width="760">

</div>

---

## 为什么在 Vibe Coding 和日常聊天里这么顺手？

写代码进入 Vibe Coding 时代后，每天绝大多数输入不再是敲代码，而是高频给 Claude、Codex、Cursor、ChatGPT 或微信 / Slack 发指令。

但市面上大多数 macOS 语音工具还在卷模型和订阅费，交互全停留在老一套键盘流程：**按快捷键 → 说话 → 松手等字出来 → 确认光标 → 手动按回车发送 → 说错了 `Cmd+A` 删除重来**。

**咻（VoicePointer）**把「说话、检查、发送、撤回、清空」全部压缩进手本来就搭着的 **Mac 触控板** 和 **Magic Mouse** 里——不用再反复把手挪回键盘敲字、敲回车、删重来，省掉一大堆多余操作，完全没有操作压力：

- **桌面用 Magic Mouse**：双指按压说话，整只鼠标往前一推直接发送、往回一拉直接撤回，一只鼠标手势全都解决。
- **笔记本不带鼠标用触控板**：三指按压说话，上推直接发送、下滑直接撤回，工位、沙发、咖啡馆随时轻松开工。

| 设备 | 起手说话 | 往前推 / 上滑松手 | 原地松手 | 往回拉 / 下滑松手 |
| :--- | :--- | :--- | :--- | :--- |
| **Mac 触控板** | **三指按压**并按住说话 | 落字并**直接发送** | **只输入文字**，先看一眼 | **撤回**刚才那句（连滑两次清空输入框） |
| **Magic Mouse** | **双指按压**并按住说话 | **整只鼠标往前推**，直接发送 | **只输入文字**，先看一眼 | **整只鼠标往回拉**，撤回刚才那句 |

- **支持「两步发送」**：说完先原地松手看一眼字有没有错；确认没问题，再轻按一下不说话直接往前一推就发出去——**依然不用碰键盘**。
- **跟着手走的触觉反馈**：推过发送 / 撤回阈值时提供清晰的触控板震动反馈，盲操作也能确认落区。

---

## 真正每天用得住的细节

交互顺手之外，所有脏活累活都按高频日常使用打磨过：

- **识别引擎自己选（MIT 免费开源，无月费）**：
  - **豆包输入法**：直接协同系统已安装的豆包语音输入，开箱即用。
  - **本地离线模型（Apple Silicon MLX）**：应用内直接下载并运行 **Qwen3-ASR（0.6B / 1.7B）**，断网可用、隐私留在本地。
  - **在线 API（BYOK）**：接入你自己的阿里云百炼、Groq 或 OpenAI 兼容接口，自带个人词库与纠错记忆。
- **锁死起手输入框，不误发、不误删**：通过 macOS Accessibility 绑定起手输入框，中途切窗口绝不把消息发错地方；针对微信、Claude、ChatGPT、Codex、Slack、Telegram 及各类 Electron / ProseMirror 富文本编辑器做了空框占位符识别与吞回车自动重试。
- **蓝牙耳机不降音质**：连接 AirPods 等蓝牙耳机听歌时，默认改用 Mac 本机麦克风收音，避免系统把耳机切进低音质通话模式。
- **剪贴板无损、绝不卡主线程**：离主线程 150ms 超时快照保护，不因大文件或慢剪贴板卡死界面，落字后自动还原原剪贴板内容。
- **妙控鼠标防误触微调**：内置触点密度与落指判定调校，精准区分日常单指点击和双指按压说话。

---

## 下载安装

> **系统要求**：Apple Silicon（M1 / M2 / M3 / M4）Mac，macOS 14.0 及以上。

1. 前往 [**Releases · v0.5.106**](https://github.com/kenyupersonal-maker/voicepointer-oss/releases/tag/v0.5.106) 下载 `VoicePointer-0.5.106-macos-arm64.zip`。
2. 解压后将 `VoicePointer.app` 拖入「应用程序（`/Applications`）」。
3. 当前体验版使用本地签名、尚未经 Apple 公证。如首次打开被 macOS 拦截，在终端执行一次解除隔离后重新打开即可（[Apple 官方说明](https://support.apple.com/zh-cn/102445)）：
   ```sh
   xattr -cr /Applications/VoicePointer.app
   ```
4. 启动后按引导开启 **辅助功能**、**输入监控** 与 **麦克风** 权限即可使用。

---

## 从源码构建

需要 Apple 芯片 Mac、macOS 14+ 和装有 Swift 6 的 Xcode Command Line Tools：

```sh
git clone https://github.com/kenyupersonal-maker/voicepointer-oss.git
cd voicepointer-oss
bash scripts/build-from-source.sh
```

编译产物位于 `.cache/maintenance04-build/`。源码构建包含完整手势引擎、界面、语音接入与皮肤代码（不含预打包的 Python 本地模型环境；如需开箱即用的离线模型环境，请直接下载 [Releases 安装包](https://github.com/kenyupersonal-maker/voicepointer-oss/releases/tag/v0.5.106)）。

---

## 顺带一提：10+ 款可换皮肤

交互顺手是第一位，不过我们也顺手用原生 Metal 做了 10+ 款随语音强弱和推拉方向实时响应的圆盘 / 小球皮肤（系统液态玻璃、水墨飞白、声纹、磁流体、液态金属、泡泡、点阵、沙、等离子球等）。喜欢低调就用极简小圆盘，想换手感也可以随时切换。

<details>
<summary>展开查看皮肤预览（点击展开）</summary>

<br>

<div align="center">
<img src="docs/hero-demo.gif" alt="Metal 皮肤实时手势形变演示" width="760">
<br><br>
<img src="docs/skins-gallery.png" alt="Metal HUD 皮肤一览" width="760">
</div>

</details>

---

## 支持作者

如果这套手势让你在 Mac 上说话发消息顺手了不少，欢迎点一颗 **Star**，也欢迎请作者喝杯咖啡：

- [PayPal 支持作者](https://paypal.me/KenYu8171)
- 或使用支付宝扫码（应用内「设置 → 打赏」也提供其他方式）：

<img src="docs/alipay.png" alt="支付宝打赏二维码" width="184">

---

## 开源协议

源码采用 [MIT 许可证](LICENSE)。第三方组件与模型分别适用各自的许可证，详见 [NOTICE](NOTICE)。
