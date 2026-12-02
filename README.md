# 尤湖沿影视｜独立 Flutter 工程

本分支 flutter-independent 专门推进独立 Flutter 客户端，不覆盖 main 分支现有的 Android 构建流程，也不修改 resource-hub 生产配置。

## 当前可验证里程碑

- Flutter 3.50.0 托管 CI：SDK/Android 环境检查、依赖解析、静态分析、单元测试和 Android Debug APK 构建。
- SQLite 多接口数据模型：多个 JSON 配置可同时保存；HTTPS URL 规范化和重复检测；唯一默认接口。
- 缓存安全：新 JSON 通过结构校验后才允许事务性替换缓存；校验失败只记录错误状态，保留上次成功 JSON 和成功时间。
- 离线数据：配置表保存最近一次成功 JSON；收藏和观看历史使用独立表，不依赖配置记录。
- 远程导入：仅允许 HTTPS，最多跟随 3 次 HTTPS 重定向；20 秒总超时；状态码检查；2 MiB 响应流限制；严格 UTF-8 与 JSON 结构验证。
- 本地导入：通过系统文件选择器导入 JSON，流式读取并执行同样的 2 MiB 限制及 JSON 校验。
- APP 首页：在 Android/iOS/macOS 内嵌展示用户主网站 `https://huqingci1234.github.io/hmh-share/`，提供页面刷新、轻微往返漂浮的网址展示和问题反馈邮箱 `89181207@aliyun.com`；Windows 等未接入 WebView 的平台提供系统浏览器打开入口。此功能只在 APP 内加载网站，不修改网站仓库或网页内容。
- 设置界面：多接口列表、添加、重命名、删除、唯一默认切换、刷新、修改 URL 后重新下载验证，以及上次成功/错误状态。
- 资源目录 V1：从当前默认配置的离线 JSON 缓存读取站点和直播分组；支持按站点名称/标识、直播分组/频道名称本地搜索；远程 API 和播放列表地址仅作为数据保存，不执行远程脚本或自动请求。
- 媒体数据解析 V1：新增通用影视条目、分页、详情、播放源和集数数据模型；解析常见 TVBox/MacCMS JSON 的 list、data、data.list 结构及 vod_* 字段；播放地址只拆分为惰性字符串，不发起请求、不交给播放器。
- 站点 API 网络层 V1：新增显式调用的 HTTPS GET 客户端，保留原有查询参数并支持附加分页/搜索参数；手动处理最多 3 次 HTTPS 重定向并拒绝降级；统一总超时、HTTP 200 状态校验、响应大小限制和严格 UTF-8；最后交由影视列表/详情解析器验证 JSON 结构。此服务当前尚未接入资源目录 UI。
- M3U 本地导入/持久化 V1：支持系统文件选择器导入 .m3u/.m3u8；本地流式读取，15 秒读取超时、2 MiB 文件上限、严格 UTF-8 解码、最多 5000 个频道；完整解析和验证通过后才写入 SQLite。数据库升级为版本 2，并为既有版本 1 数据库增加 M3U 播放列表表；频道名称、地址及 tvg/group 元数据保存在本机，支持多列表、唯一默认列表、删除默认列表后自动提升剩余列表。设置页可查看分组和每组前 30 个频道；其余频道仍完整离线保存。所有 stream/logo/EPG 地址只作为惰性数据，不发起请求或自动播放。
- M3U 本地直播目录 V1：资源页新增独立 M3U 标签，读取唯一默认本地列表；支持按分组、频道名称和 TVG 元数据搜索；分组频道采用弹出式懒加载列表，按 HTTPS/非 HTTPS 标记；只查看本地元数据，不请求频道地址、不自动播放。
- 收藏/观看历史 Repository V1：收藏增删查、播放进度 upsert、历史读取/清理；按 siteKey:itemId 命名空间保存，不依赖接口配置 ID。
- 收藏与历史界面 V1：独立导航入口、空状态、收藏取消、单条历史删除、清空历史、播放进度和最近更新时间展示；生产数据来自 SQLite。
- UI 数据边界：收藏/历史页面通过 `MediaLibraryStore` 接口读取数据；生产环境由 SQLite Repository 实现，widget 测试使用内存替身，避免在 Flutter fake-async 区域启动 FFI 数据库任务；SQLite 行为仍由 Repository 测试单独验证。
- 安全边界：导入内容只作为 JSON 数据保存，不执行 spider、脚本、JAR 或未知二进制插件。

## SQLite 与文件选择器平台策略

- Android、iOS/iPadOS、macOS：使用 sqflite 原生 SQLite。
- Windows（以及 CI/单元测试）：使用 sqflite_common_ffi。
- 本地数据库放在应用私有支持目录。
- file_picker 文档列出 Android、iOS、macOS、Windows 文件选择支持；各目标仍须实际设备/桌面构建验证。

## 当前尚未完成

分类/影视列表和详情页面仍未接入真实站点 API；播放器、真实播放进度自动写入及继续观看仍待开发。M3U 已接入本地文件导入、SQLite 持久化和分组预览；实际直播播放、播放列表编辑/刷新、电视遥控器体验仍待开发。Android TV 遥控器焦点/文件选择及 Android TV 实机测试尚未完成。Windows/macOS/iOS/iPadOS 平台构建与设备测试仍待执行。会员服务端、哈希兑换码、原子核销、管理员后台和三设备校验尚未实现。

## 会员规则（已确认，尚未实现）

- 基础版永久免费，基础浏览、搜索、点播/直播、收藏和历史不锁入 VIP。
- VIP：半年 ¥39.9，一年 ¥69.9；每个账号最多 3 台设备。
- 首期由管理员生成兑换码；核销、套餐和设备权限必须以后端验证为准。
- 未接入真实支付前，不显示已支付状态或自动开通会员。

## 安全与版权

仅导入用户拥有或获授权的配置和内容。旧配置中的 spider、JAR、live.txt 或其他脚本字段只可作为不执行的数据保存；不下载或运行未知插件，不抓取或分发未经授权的影视资源。

## 本分支验证

- 2026-11-30 GitHub Actions run #43 全部通过（基线 51 项测试）。
- 2026-12-01 GitHub Actions run #51 对 M3U 本地导入与 SQLite v2 代码全部通过：Flutter/Android 环境、依赖解析、`flutter analyze`、完整 `flutter test`、Android Debug APK 构建和 Artifact 上传。该次运行验证的代码提交为 `89f7b1d`，之后的 `3377198` 仅增加开发日志。APK 为未签名调试包，不是正式发布包。

推送 flutter-independent 分支会运行 .github/workflows/flutter-independent-ci.yml。CI 成功后上传 14 天有效的 Android Debug APK 构建产物。Debug APK 不能当作正式签名发布包。工作流对同一分支的验证会排队执行，不因后续提交自动取消正在运行的检查。
