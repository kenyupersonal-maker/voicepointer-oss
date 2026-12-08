<div align="center">

<img src="docs/app-icon.png" alt="咻 · VoicePointer" width="88" height="88">

# 咻 · VoicePointer

Mac 语音输入小工具，专门给触控板和 Magic Mouse 做了按压推拉手势。  
三指按触控板或双指按妙控鼠标直接说话，往前推一下发出去，原地松手留字，往回拉撤回。  
平时 Vibe Coding 发指令、聊天回消息，敲字、按快捷键、敲回车、删错字都省了。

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

## 怎么用

平时 Vibe Coding 对着 Claude、Codex、Cursor、ChatGPT 发指令，或者在微信、Slack 里回消息，用普通语音快捷键每次都要按一下开始、等字上屏、再去敲回车，说错了还得 `Cmd+A` 全选删掉。

「咻」直接借用手本来就放着的触控板和 Magic Mouse，把这些多余操作都省掉。出门带 MacBook 不带鼠标，或者平时在桌上握着妙控鼠标，用起来都很顺手，没什么操作负担。

| 设备 | 起手说话 | 往前推 / 上滑松手 | 原地松手 | 往回拉 / 下滑松手 |
| :--- | :--- | :--- | :--- | :--- |
| **Mac 触控板** | **三指按住**说话 | 字上屏并**直接发送** | **只输入文字**，先看一眼 | **撤回**刚才那句（连拉两次清空输入框） |
| **Magic Mouse** | **双指按住**说话 | **整只鼠标往前推**，直接发送 | **只输入文字**，先看一眼 | **整只鼠标往回拉**，撤回刚才那句 |

想先检查一下识别结果也没问题：说完先原地松手看一眼，觉得字对了，再轻按一下不说话直接往前推，照样直接发出去，手不用挪回键盘。推过发送或撤回位置时触控板会震一下提醒，闭着眼也能知道有没有推到位。

---

## 平时用着顺手的一些细节

- **识别引擎随便挑（MIT 开源免费）**：
  - **豆包输入法**：电脑里装了豆包可以直接联动，不用额外折腾。
  - **本地离线模型（Apple Silicon MLX）**：设置里直接下载运行 **Qwen3-ASR（0.6B / 1.7B）**，断网也能用，录音留在本地。
  - **填自己的在线 API**：支持阿里云百炼、Groq 和 OpenAI 兼容接口，带个人词库和纠错记忆。
- **锁死当前输入框**：按下去的那一刻绑定好目标输入框，中途切了窗口不会发错地方，也不会删错别处的内容。微信、Claude、ChatGPT、Codex、Slack、Telegram 和各种 Electron 富文本输入框都做了适配，包括识别空框占位符和吞回车自动重试。
- **戴蓝牙耳机不降音质**：连着 AirPods 听歌的时候，默认改用 Mac 自带麦克风收音，耳机不会突然切进很糊的通话模式。
- **不卡界面、不毁原剪贴板**：剪贴板快照放在后台线程跑（150ms 超时），大文件或慢剪贴板不会把界面卡住，贴完字自动把你原来复制的东西还回来。
- **妙控鼠标防误触**：设置里带触点密度微调，平时单指点击不会误触发双指说话。

---

## 下载安装

> 需要 Apple Silicon（M1 / M2 / M3 / M4）Mac，macOS 14.0 以上。

1. 去 [**Releases · v0.5.106**](https://github.com/kenyupersonal-maker/voicepointer-oss/releases/tag/v0.5.106) 下载 `VoicePointer-0.5.106-macos-arm64.zip`。
2. 解压后把 `VoicePointer.app` 拖进「应用程序（`/Applications`）」。
3. 现在是本地开发签名，还没做 Apple 公证。首次打开如果系统拦着，终端里跑一次下面这行再重新打开就行（[Apple 说明](https://support.apple.com/zh-cn/102445)）：
   ```sh
   xattr -cr /Applications/VoicePointer.app
   ```
4. 打开后跟着引导把 **辅助功能**、**输入监控** 和 **麦克风** 权限给上就能用。

---

## 从源码编译

需要 Apple 芯片 Mac、macOS 14+ 和带 Swift 6 的 Xcode Command Line Tools：

```sh
git clone https://github.com/kenyupersonal-maker/voicepointer-oss.git
cd voicepointer-oss
bash scripts/build-from-source.sh
```

编好的应用在 `.cache/maintenance04-build/` 里。源码构建带完整的手势、界面、语音接入和皮肤代码，不含预打包的 Python 本地模型环境。想直接用离线模型的话，直接下 [Releases 安装包](https://github.com/kenyupersonal-maker/voicepointer-oss/releases/tag/v0.5.106) 省事。

---

## 附带的可换皮肤

设置里顺手塞了十来个自己玩的悬浮皮肤（极简小圆盘、macOS 26 系统液态玻璃、水墨、声纹、磁流体、液态金属、泡泡、点阵、沙、等离子球等），喜欢低调就用默认小圆盘，想换换花样随时切。

<details>
<summary>点这里看皮肤预览</summary>

<br>

<div align="center">
<img src="docs/hero-demo.gif" alt="皮肤手势动图预览" width="760">
<br><br>
<img src="docs/skins-gallery.png" alt="皮肤一览" width="760">
</div>

</details>

---

## 支持作者

用着顺手的话欢迎点颗 **Star**，想请喝杯咖啡也可以走下面：

- [PayPal](https://paypal.me/KenYu8171)
- 或者支付宝扫码（应用里「设置 → 打赏」也有其他方式）：

<img src="docs/alipay.png" alt="支付宝打赏二维码" width="184">

---

## 开源协议

源码用 [MIT 许可证](LICENSE)，第三方组件和模型按各自协议，见 [NOTICE](NOTICE)。
