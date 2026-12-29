# my-homebrew-tap

个人维护的 macOS Homebrew Tap，跟踪 [QQ](https://im.qq.com/) 和 [腾讯文档](https://docs.qq.com/home/download) 的官方下载渠道。仓库公开，未获腾讯或 Homebrew 官方背书。仓库只存放代码和 Cask，不托管安装包、账号信息或临时下载链接。

## 添加与查版本

仓库名未采用 Homebrew 默认的 `homebrew-` 前缀，首次添加要带完整地址。

```sh
brew tap xinyang20/my-homebrew-tap https://github.com/xinyang20/my-homebrew-tap.git
brew trust --command xinyang20/my-homebrew-tap/tencent-versions
brew tencent-versions
```

`brew tencent-versions --offline` 只查询本机。在线查询使用 curl 和 jq。QQ 可能从用户目录加载更新，主程序版本、应用包版本和 Homebrew 登记版本可以不同。查询命令不会读取聊天内容。

## 已经安装 QQ 或腾讯文档

添加 Tap 不会自动接管原有 Cask，也不会消除原有的 disabled 警告。已有 `qq`、`tencent-docs` 或同名应用时，先保留当前安装。避免 `--zap`、强制覆盖和直接修改 Caskroom。迁移前应确认本地聊天记录、文件和未同步文档都有可恢复的备份。不要让两个 Cask 管理同一应用。

## 全新安装

仅在没有对应旧应用及旧登记的 Mac 上使用。先确认 [同步任务](https://github.com/xinyang20/my-homebrew-tap/actions/workflows/sync.yml) 已生成目标 Cask。

```sh
brew install --cask xinyang20/my-homebrew-tap/qq-direct
brew install --cask xinyang20/my-homebrew-tap/tencent-docs-direct
```

从本 Tap 安装后，可执行 `brew update`，再运行 `brew outdated --cask` 和 `brew upgrade --cask qq-direct tencent-docs-direct`。应用内更新仍可能改变运行版本。

## 自动同步

GitHub Actions 每天在 UTC 02:23 和 14:23 计划执行，支持手动运行。修改工作流、脚本或下载逻辑也会触发同步。公开仓库连续 60 天无活动时，GitHub 可能[停用计划运行](https://docs.github.com/en/actions/reference/workflows-and-actions/events-that-trigger-workflows#schedule)。

- 同步时分别查询 QQ 官网的 CDN 和备用接口，在下载路径符合要求的结果中按完整版本号选择最新版。一个接口不可用时使用另一个，两个都不可用时报告失败。上游返回旧版时保留当前 Cask，并在 Actions 中提示。
- 新版本在 macOS runner 上下载，挂载为只读，检查 Apple 签名、开发者团队、Bundle ID 和版本。校验通过才生成带 Homebrew 校验字段的 Cask。腾讯文档同时核验 Apple Silicon 与 Intel。
- 仅提交两个 Cask 文件。一个应用失败时保留它的旧版本，另一个可以独立更新。失败会在 Actions 页面显示。
- 下载时通过腾讯官方接口获取时效链接。腾讯文档只向当前发行版本提供链接，官网版本已变化时需等待下一轮同步。不同网络区域可能看到不同版本。
- 下载策略依赖 Homebrew 的 Ruby 接口。Homebrew 或腾讯下载接口变化时可能需要调整。安装前再次检查应用签名。没有清理用户目录的规则。

## 开发验证

在 macOS 上用 Homebrew 7 测试。预览只查询版本、测试小范围下载并在内存中解析 Cask，不改本机安装。

```sh
brew ruby -- "$PWD/script/test_qq_release.rb"  # 离线验证 QQ 版本选择
brew ruby -- "$PWD/script/sync.rb" --preview
```

维护者可用 `--publish` 在工作目录生成新版 Cask，脚本本身不会提交或推送，也不会安装应用。
