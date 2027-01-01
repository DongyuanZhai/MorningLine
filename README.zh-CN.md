<p align="center">
  <img src="docs/images/icon.png" width="88" alt="晨线日出图标">
</p>

<h1 align="center">晨线 · MorningLine</h1>
<p align="center"><strong>每天早上，把 AI 动态、论文和开源工具收进一份中英双语简报。</strong></p>
<p align="center">macOS 14 及以上 · Apple 芯片 · SwiftUI 与 Python</p>
<p align="center"><a href="README.md">English</a> · <a href="#离线试读">离线试读</a> · <a href="#安装到-mac">安装</a> · <a href="#隐私与费用">隐私与费用</a></p>

![晨线桌面版的今日简报、情报流和项目榜单](docs/images/home.png)

晨线是一款原生 Mac 阅读器。打开首页，就能看到七个公开来源的最新内容。抓取资讯、搜索和个性化推荐都可以在没有 API 密钥的情况下使用。按需开启 AI 分析后，还能阅读中文摘要、论文解读和趋势观察。

*截图和离线演示均使用虚构内容。*

**中英双语**　点击工具栏里的「EN」或「中文」，也可以按 ⌥⌘L 切换。默认使用简体中文，偏好保存在这台 Mac 上。在文章页点「中英对照」，可同时查看原文摘录和中文导读。中文导读概括原文，可能省略细节。切换语言不会重新抓取，也不会额外调用 OpenAI。

**本机翻译**　只有一种语言时，晨线会保留原文。在 macOS 26 及以上、使用 Swift 6.2 和对应 SDK 构建的版本中，可在「设置 → 本机翻译」选择让系统补译。功能默认关闭，首次启用时系统可能会请求下载语言包。晨线会对照原句，在本机校正常见 AI 术语，例如模型权重、智能体和推理延迟。术语校正只处理系统补译的文字，原文和已有导读保持不变。译文只在内存中缓存。独立的密钥、定时工具和 HTML 简报仍使用中文。

![中文导读和英文原文摘录](docs/images/bilingual.png)

## 早上怎么读

- **今日简报**　可设置每天早上 08:15 自动更新。某个来源不可用时，保留缓存并标明上次采集时间。
- **趋势观察**　每条判断至少关联两份材料。点击主题查看近七天的条目数，点击日期查看相应文章。没有采集记录的日期留空，折线在此处断开。
- **前沿论文与开源项目**　论文解读区分研究问题、方法和复现建议。项目介绍依据公开简介和语言信息整理，具体实现请查阅原仓库。
- **为你推荐**　根据兴趣、收藏主题和阅读记录，在本机挑选最多八条资讯。按 ⌘F 搜索最近 30 期和全部收藏。

**Mac 阅读操作**　宽窗口同时显示侧栏、文章列表和正文。按 ⌘[ 或 ⌘] 前后翻篇，⌘D 切换收藏，⌘O 打开原文，Esc 返回列表。点击侧栏进度环查看未读，按 ⌥⌘S 折叠侧栏，⇧⌘L 切换列表密度。搜索框旁的滑杆菜单可切换浅色、深色或跟随系统。

在 macOS 26 及以上系统上，使用 Swift 6.2 及以上和 macOS 26 或更新的 SDK 构建后，侧栏、搜索框和阅读工具栏会自动使用 Liquid Glass。正文保持实底。开启「降低透明度」或「增强对比度」后，控件也会改用实底。旧系统沿用原有布局。

| 趋势观察与关联材料 | 小窗口深色外观 |
| --- | --- |
| ![趋势分析和对应资料](docs/images/signals.png) | ![深色外观](docs/images/compact.png) |

内置来源包括 IT之家、OpenAI、Google DeepMind、Hugging Face 博客与论文、GitHub Trending 和 Product Hunt。具体订阅地址和过滤规则见[采集代码](site/collect.py)。

## 离线试读

用 Python 3.9 或更新版本生成一份独立 HTML 样例。只用标准库，无需安装应用。生成过程不联网，也不会读取已安装的晨线资料。

```sh
git clone https://github.com/DongyuanZhai/MorningLine.git
cd MorningLine
python3 -I setup/demo.py
```

用浏览器打开脚本输出的文件。Mac 上也可以执行 `open ".cache/demo/data/晨线 · AI 情报站.html"`。演示文章链接指向 example.org。网页版的收藏和已读记录保存在当前浏览器，个性化推荐在 Mac 主程序中使用。

## 安装到 Mac

需要使用 Apple 芯片的 Mac、macOS 14 或更新版本，以及带有 Swift 5.9 或更新版本编译器的 Apple 命令行开发工具。在仓库目录中执行以下命令。本预览版采用本机编译和临时签名，无需管理员权限或开发者账号。

```sh
/bin/bash desktop/build.sh
/bin/bash setup/build.sh
/bin/bash setup/schedule_build.sh
/usr/bin/python3 -I setup/install.py
```

安装器会核对三个应用组件，检测到已安装的版本时会停止。首次安装默认关闭 AI 分析和定时更新。运行以下命令采集第一期公开资讯，打开主程序。

```sh
/usr/bin/python3 -I "$HOME/Library/Application Support/MorningLine/site/update.py" --daily
open "$HOME/Applications/晨线.app"
```

在「设置 → 定时设置」启用定时任务。登录后，Mac 按本地时间 08:15 检查更新，错过时可在之后每小时的第 15 分钟补更，最晚 23:15。关机期间无法运行。按 ⌘I 查看来源与本期用量，按 ⌘R 重新读取本机简报。

## 隐私与费用

- **本机资料**　简报、偏好、收藏和调用记录位于 `~/Library/Application Support/MorningLine/data/`。请勿将该目录或实际生成的 HTML 上传到仓库。更新时会直接访问公开资讯源。
- **可选分析**　在「设置 → 设置密钥」中填写自己的 OpenAI 项目密钥，由 macOS 登录钥匙串保管。分析仅发送公开标题、简介、摘要节选、项目主语言和以此生成的要点。兴趣、收藏和阅读记录留在本机。
- **费用控制**　模型为 GPT-5.4 mini，每个 UTC 日最多尝试 10 次，失败即停。应用按本机每日 25,000 个 token 的预算预留空间。其他项目的用量不在本机统计范围内，模型调用可能收费。请查看 [OpenAI API 价格](https://openai.com/api/pricing/)和[数据控制设置](https://platform.openai.com/settings/organization/data-controls/sharing)。
- **随时暂停**　关闭「启用 AI 分析」会停止后续模型请求，正常采集仍可继续。在本机移除密钥后，如需撤销该密钥，请到提供方控制台操作。

## 开发与测试

| 目录 | 功能 |
| --- | --- |
| [desktop](desktop) | AppKit 和 SwiftUI 阅读器、推荐、通知及绘图 |
| [site](site) | Python 采集、可选分析、存档和网页生成 |
| [setup](setup) | 钥匙串工具、定时任务、安装器与演示数据 |

执行 `python3 -I test_dawn.py` 测试后台逻辑。Mac 上运行 `/bin/bash desktop/test.sh` 还会测试阅读器和安全输入框。构建完成后，可用 `/usr/bin/python3 -I setup/test_install.py` 在临时目录验证首次安装和防覆盖行为。

首个公开预览版以源码形式提供。提交问题时，建议用演示数据复现，先移除日志中的个人路径、凭据和阅读记录。
