<div align="center">

<img src="docs/app-icon.png" alt="咻 · VoicePointer" width="96" height="96">

# 咻 · VoicePointer

**手势驱动的 macOS 原生语音输入圆盘**  
按住说话，松手留字，上推直接发送，下滑一键撤回。

[简体中文](README.md) · [English](README_EN.md)

[![macOS](https://img.shields.io/badge/macOS-14%2B%20Apple%20Silicon-000000?logo=apple&logoColor=white)](https://github.com/kenyupersonal-maker/voicepointer-oss/releases/tag/v0.5.106)
[![Swift 6 + Metal](https://img.shields.io/badge/Swift%206-Metal%20HUD-F05138?logo=swift&logoColor=white)](scripts/build-from-source.sh)
[![Release](https://img.shields.io/badge/Release-v0.5.106-34C759)](https://github.com/kenyupersonal-maker/voicepointer-oss/releases/tag/v0.5.106)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

<br>

<img src="docs/hero-demo.gif" alt="咻 · VoicePointer 实时手势与 Metal 着色器皮肤演示" width="840">

</div>

---

## 为什么做「咻」？

日常在微信、Claude、ChatGPT、Slack、笔记和终端里高频语音输入时，传统快捷键方案总是需要反复「按快捷键 → 说完 → 切回输入框 → 按回车 / 全选删除」。

**咻（VoicePointer）** 直接把语音输入变成一个跟手弹出的触控手势圆盘：手指不离触控板或 Magic Mouse，一气呵成完成「说话 → 检查 / 发送 / 撤回」。

### 核心手势

| 手势动作 | 效果 | 典型场景 |
| :--- | :--- | :--- |
| **按住说话，原地松手** | 将文字落进当前输入框，不发送 | 先看一眼识别结果，或继续补写 |
| **按住说完，向上推松开** | 落字并直接回车发送（也支持松手看字后，再轻按直接上推发送） | 聊天工具、AI 对话框秒发消息 |
| **按住下滑松开** | 撤回本次口述；连续两次下滑清空当前输入框 | 说错了顺手重来，不碰键盘 |

---

## 特性亮点

- **原生 Swift 6 + Metal 渲染**：轻量化菜单栏常驻应用，光标附近实时弹出语音圆盘，提供 **10+ 款原生 Metal 着色器与系统液态玻璃皮肤**（墨、声纹、磁流体、液态金属、泡泡、点阵、沙、等离子球、Astra、黑洞、液态玻璃大/小圆盘），随语音强弱与手势方向实时形变并附带触控板震动反馈。
- **多种识别引擎自由切换**：
  - **豆包输入法**：直接协同系统已安装的豆包语音输入，零额外配置。
  - **本地离线模型（Apple Silicon MLX）**：内置下载与管理 Qwen3-ASR（0.6B / 1.7B），完全本地推理、保护隐私。
  - **在线 API（BYOK）**：支持阿里云百炼、Groq、OpenAI 兼容接口，自带个人词库与纠错记忆。
- **目标锁定与剪贴板保护**：
  - 通过 macOS Accessibility 锁定起手输入框，切换窗口绝不误发、绝不误删。
  - 适配微信、Claude、ChatGPT、Codex、Slack、Telegram 及各类 Electron / ProseMirror 富文本编辑器，识别空框占位提示与吞回车自动重试。
  - 离主线程非阻塞剪贴板快照（150ms 超时保护），绝不因大文件/慢剪贴板卡死界面，粘贴后自动无损还原原剪贴板。

<div align="center">
<img src="docs/skins-gallery.png" alt="咻 · VoicePointer Metal HUD 皮肤一览" width="840">
</div>

---

## 下载安装

> **系统要求**：Apple Silicon（M1 / M2 / M3 / M4）Mac，macOS 14.0 及以上（液态玻璃皮肤需 macOS 26+）。

1. 前往 [**Releases · v0.5.106**](https://github.com/kenyupersonal-maker/voicepointer-oss/releases/tag/v0.5.106) 下载 `VoicePointer-0.5.106-macos-arm64.zip`。
2. 解压后将 `VoicePointer.app` 拖入「应用程序（`/Applications`）」。
3. 体验版目前使用本地开发签名、尚未经 Apple 公证。如首次打开提示「无法验证开发者」或「已损坏」，在终端运行一次解除隔离属性后重新打开即可（[Apple 官方说明](https://support.apple.com/zh-cn/102445)）：
   ```sh
   xattr -cr /Applications/VoicePointer.app
   ```
4. 首次启动按应用内引导开启 **辅助功能**、**输入监控** 与 **麦克风** 权限即可使用。

---

## 从源码构建

需要 Apple 芯片 Mac、macOS 14+，以及装有 Swift 6 的 Xcode Command Line Tools：

```sh
git clone https://github.com/kenyupersonal-maker/voicepointer-oss.git
cd voicepointer-oss
bash scripts/build-from-source.sh
```

编译产物位于 `.cache/maintenance04-build/`。源码构建包含完整界面、手势、Metal 着色器皮肤与语音接入代码（不含预打包 Python 环境；如需开箱即用的本地离线模型运行环境，请直接下载 [Releases 安装包](https://github.com/kenyupersonal-maker/voicepointer-oss/releases/tag/v0.5.106)）。

---

## 支持作者

如果「咻」让你的 Mac 日常输入顺手了一些，欢迎点一颗 **Star**，也欢迎请作者喝杯咖啡：

- [PayPal 支持作者](https://paypal.me/KenYu8171)
- 或使用支付宝扫码（应用内「设置 → 打赏」也提供其他方式）：

<img src="docs/alipay.png" alt="支付宝打赏二维码" width="184">

---

## 开源协议

源码采用 [MIT 许可证](LICENSE)。第三方组件与模型分别适用各自的许可证，详见 [NOTICE](NOTICE)。
