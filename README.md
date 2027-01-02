# my-homebrew-tap

个人维护的 macOS Homebrew Tap。TokenDog 和 Uttervia 跟踪各自的 GitHub 正式版，QQ 和腾讯文档跟踪腾讯官方下载渠道。仓库不托管安装包、账号信息或临时下载链接，未获腾讯或 Homebrew 官方背书。

| 产品 | Cask | 发布渠道与系统要求 |
| --- | --- | --- |
| [TokenDog](https://tokendog.xinyang20.cn/) | `tokendog` | [GitHub Releases](https://github.com/xinyang20/TokenDog/releases/latest)，Apple Silicon，macOS 14+ |
| [Uttervia](https://uttervia.xinyang20.cn/) | `uttervia` | [GitHub Releases](https://github.com/xinyang20/Uttervia/releases/latest)，Apple Silicon，本地听写需要 macOS 13.3+，本地文字整理、翻译与改写需要 macOS 14+ |
| [QQ](https://im.qq.com/) | `qq-direct` | QQ 官网 Mac 版 |
| [腾讯文档](https://docs.qq.com/home/download) | `tencent-docs-direct` | 官网 Apple Silicon 和 Intel 版 |

## 添加与查版本

仓库名未采用 Homebrew 默认的 `homebrew-` 前缀，首次添加要带完整地址。已添加的用户可用 `brew update` 刷新本地 Tap。

```sh
brew tap xinyang20/my-homebrew-tap https://github.com/xinyang20/my-homebrew-tap.git
```

按需信任并运行查询命令。两条命令都支持 `--offline`，仅查询本机。

```sh
brew trust --command xinyang20/my-homebrew-tap/product-versions
brew product-versions
brew trust --command xinyang20/my-homebrew-tap/tencent-versions
brew tencent-versions
```

`brew product-versions` 对照 TokenDog 和 Uttervia 在 `/Applications` 下的应用包版本、Homebrew 安装登记、本地 Tap 版本和 GitHub 正式版。在线查询仅请求公开发行信息，不下载 DMG。上游已发布但 Tap 尚未同步时，两者可能不同。

`brew tencent-versions` 在线查询使用 curl 和 jq。QQ 可能从用户目录加载更新，主程序版本、应用包版本和 Homebrew 登记版本可以不同。查询命令不会读取聊天内容。

## 全新安装与更新

添加 Tap 不会自动接管原有应用或消除原有的 disabled 警告。已有同名应用、`qq` 或 `tencent-docs` 登记时，先保留当前安装。避免 `--zap`、强制覆盖和直接修改 Caskroom。迁移前应确认用量账本、词典、听写历史、聊天记录、文件和未同步文档都有可恢复的备份。不要让两个 Cask 管理同一应用。

仅在没有对应旧应用及旧登记的 Mac 上按需选择一条命令。

```sh
brew install --cask xinyang20/my-homebrew-tap/tokendog
brew install --cask xinyang20/my-homebrew-tap/uttervia
brew install --cask xinyang20/my-homebrew-tap/qq-direct
brew install --cask xinyang20/my-homebrew-tap/tencent-docs-direct
```

TokenDog 和 Uttervia 目前未经 Apple 公证，首次打开可能出现系统安全提示，详见各自官网。Uttervia 的本地模型由应用按需下载。Homebrew 的系统版本约束按 macOS 大版本设置，Uttervia 在 Ventura 上使用本地听写前需确认系统至少为 13.3。

从本 Tap 安装后，运行 `brew update` 和 `brew outdated --cask` 查看更新。退出相应应用，再用 `brew upgrade --cask tokendog` 等命令升级已安装的 Cask。应用内更新仍可能改变运行版本。

## 自动同步

[GitHub Actions](https://github.com/xinyang20/my-homebrew-tap/actions/workflows/sync.yml) 每天在 UTC 02:23 和 14:23 计划执行，支持手动运行。修改工作流、脚本、命令或下载逻辑也会触发同步。公开仓库连续 60 天无活动时，GitHub 可能[停用计划运行](https://docs.github.com/en/actions/reference/workflows-and-actions/events-that-trigger-workflows#schedule)。

- TokenDog 和 Uttervia 查询各自的 GitHub `releases/latest`，只接受正式版 `vX.Y.Z` 对应的同名 DMG。Cask 使用固定版本地址。下载后先与 GitHub 附件校验值比对，再只读挂载，检查应用签名完整性、Bundle ID、版本和 arm64 架构。临时签名无法验证开发者身份。同版本附件变化时保留原 Cask 并报错。
- QQ 分别查询官网 CDN 和备用接口，在下载路径符合要求的结果中按完整版本号选择最新版。一个接口不可用时使用另一个，两个都不可用时报告失败。腾讯文档同时核验 Apple Silicon 与 Intel。腾讯应用都要检查 Apple 签名、开发者团队、Bundle ID 和版本。
- 腾讯下载策略通过官方接口获取时效链接，依赖 Homebrew 的 Ruby 接口。腾讯文档只向当前发行版本提供链接，官网版本已变化时需等待下一轮同步。不同网络区域可能看到不同版本。
- 上游返回旧版时保留当前 Cask 并提示。每个应用独立同步，工作流仅提交校验通过的 Cask 文件，并在 Actions 中报告失败。安装前再次检查应用签名，没有清理用户目录的规则。

## 开发验证

在 macOS 上使用 Homebrew 7。预览查询上游版本、对腾讯安装包做小范围下载测试，并在内存中解析 Cask，不改本机安装。

```sh
brew ruby -- "$PWD/script/test_qq_release.rb"
brew ruby -- "$PWD/script/test_product_release.rb"
brew ruby -- "$PWD/script/sync.rb" --preview
brew ruby -- "$PWD/script/sync.rb" --preview tokendog uttervia
```

维护者可用 `--publish` 在工作目录生成新版 Cask。两种模式都可在参数后列出目标 Cask，默认检查全部。脚本本身不会提交、推送或安装应用。
