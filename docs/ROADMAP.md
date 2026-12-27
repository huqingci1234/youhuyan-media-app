# 尤湖沿影视 Flutter 工程路线图

最后更新：2026-12-26

## 平台范围

- 主线：Android 手机、Android TV、Windows、macOS、iOS/iPadOS。
- Apple TV/tvOS：已取消，不开发。
- 鸿蒙手机：独立评估 Flutter for OpenHarmony、SDK、网络/存储/视频插件；验证不充分时暂缓，不阻塞主线。

## 已完成（源码层；仍以 CI/设备验证状态为准）

- [x] 建立独立 Flutter 分支 `flutter-independent`，不改动 `resource-hub`。
- [x] 多个 TVBox JSON 配置的 SQLite 保存、唯一默认、重复 URL 检查、缓存校验与事务性更新。
- [x] 本地 JSON 文件导入和 HTTPS 远程 JSON 导入验证；不执行 spider、脚本或 JAR。
- [x] 资源目录读取默认 JSON 离线缓存，展示站点和内嵌直播分组，并提供本地名称搜索。
- [x] 影视条目、详情、播放源和分页响应的解析模型。
- [x] TVBox/MacCMS 分类元数据解析：支持顶层 `class`、`class_list`，以及 `data.class` / `data.class_list` / `data.categories`；分类 ID 去重、无效项跳过、错误容器拒绝。
- [x] 受控 HTTPS 站点 API GET 客户端已接入站点预览 UI：目录列表、分类筛选、关键词搜索、分页、错误重试和空结果状态；播放地址仍不触发。
- [x] M3U/M3U8 本地文件导入、2 MiB/5000 频道限制、严格 UTF-8 解析、SQLite v1→v2 迁移、多列表和唯一默认列表。
- [x] 收藏和观看历史独立于接口与 M3U 配置保存。
- [x] M3U 本地直播目录接入资源页：默认列表读取、分组列表、频道/TVG 搜索和频道详情表单式查看；频道地址保持惰性数据，不执行播放或网络请求。
- [x] GitHub Actions Flutter 3.50.0、静态分析、完整测试和 Android Debug APK 构建流水线。2026-12-01 run #51 已验证当时的代码提交 `89f7b1d` 全部成功。


## 首页与接口中心交互决策（2026-12-03）

- APP 首页直接加载用户现有主网站：`https://huqingci1234.github.io/hmh-share/`；展示真实网页本身，不是截图、海报、背景动画或轮播替代品。
- 首页以横屏沉浸式布局为优先，网页在应用内持续自动纵向滚动展示；保留暂停/恢复自动滚动和手动触摸/遥控器滚动能力。到达底部后的回顶/循环节奏作为体验参数，须在实现与设备测试时校准。
- 只在 APP 内嵌入访问；不得修改 `hmh-share` 网站、仓库、样式或内容。网页内导航与外部链接需有受控处理，避免离开应用后无法返回。
- JSON / M3U 链接粘贴导入、文件导入和多接口管理属于独立的“接口”功能页，不混进主网站网页内容，也不把网站 URL 当成影视 JSON 接口。
- 平台实施前置条件：先验证 WebView 插件对 Android、iOS/iPadOS、macOS 的支持；Windows 必须单独验证 WebView2 运行时与插件方案。若某平台无法可靠内嵌，不得用静态截图冒充网页，需明确标记平台差异。
- 本条是已确认的产品行为，不代表 WebView 已完成；实际编码、自动滚动生命周期、TV 遥控器焦点及横竖屏行为仍待实现和 CI/设备验证。


## 开发记录补充（2026-12-06）

- CI run #60（提交 `880b59e`）的环境准备、依赖解析和静态分析通过；Widget 测试仍失败，Android Debug APK 因测试失败被跳过。
- 复核失败栈后确认：测试把 `Scrollable` 错当作频道 ListView 的后代；实际它是 ListView 的祖先。
- 2026-12-07 已修正测试 Finder，改为从 `m3u-channel-list` 向上定位祖先 `Scrollable`；UI 与频道安全处理逻辑未变。修复提交后的 CI 待复验。



## 开发记录补充（2026-12-08）

- 复核 2026-12-07 CI Run #61：Flutter 环境、依赖解析和静态分析通过；Widget 测试在 `scrollUntilVisible` 中因 Scrollable Finder 未命中而失败，Android Debug APK 被跳过。
- 根因进一步定位为 Finder 方向仍然错误：Scrollable 是带 `m3u-channel-list` Key 的 ListView 的后代。已改为 descendant Finder，测试 UI 与频道安全逻辑不变。
- 修复提交 `50a33e1` 已进入 `flutter-independent`，等待新 CI 复验。

## 最近验证（2026-12-11）

- 独立分支最新提交 `17db030` 的 CI Run #66（2026-12-10）已成功：Flutter 3.50.0 环境、依赖解析、静态分析、完整测试、Android Debug APK 构建和 artifact 上传全部通过。
- Run #66 上传了 `youhuyan-flutter-independent-debug-apk`（约 93 MB）。这是未签名 Debug APK，仅用于开发验证，不是正式发布包，也未进行真机验收。
- 新增设置页「一键添加尤湖沿接口」：首次导入现有 `yuhuyan.json` 并设为默认；若规范化 URL 已存在则直接切换默认，避免重复添加。导入仍经过现有 JSON 验证和 SQLite 缓存流程；不执行 spider/JAR/远程脚本。
- M3U 懒加载分组测试修复已在 Run #65 成功；后续 Run #66 再次全绿。

## 正在推进

- [x] TVBox HTTPS API 客户端已接入影视站点目录预览的分类、分页和搜索 UI（2026-12-16；Run #73 全绿）。
- [x] 目录预览已增加 API client 注入点（2026-12-21；提交 f41fa3d8，Run #74 全部成功）。
- [ ] 为目录预览补充独立 Widget 测试（搜索、分类、分页、错误、空结果）。
- [x] 2026-12-26：新增详情弹窗 Widget 测试，覆盖详情成功展示、token/HTTPS 请求参数、播放 URL 惰性展示及失败重试；提交 `de215231`，CI 待验证。
- [x] 2026-12-25：目录影片条目已连接详情弹窗；详情展示基本元数据、线路和剧集名称，提供加载/失败重试；播放 URL 保持惰性数据，不触发播放器。
- [ ] M3U 列表编辑/替换、授权远程刷新策略和 EPG（必须先完成来源验证及缓存回滚保护）。

## 后续主线

- [ ] 选择适配目标平台的播放器插件，支持清晰度、字幕、音轨和播放进度记忆。
- [ ] 继续观看、收藏和历史与实际播放器状态联动。
- [ ] Android TV 遥控器焦点导航、返回键、长按和大屏布局。
- [ ] Windows/macOS/iOS/iPadOS 工程生成、构建、签名/打包与真实设备测试。
- [ ] 会员服务端：半年 ¥39.9、一年 ¥69.9，兑换码哈希存储、原子核销、防重放、3 台设备上限、管理员后台；基础播放永久免费。
- [ ] 逐平台核验商店政策与数字服务支付合规；未接入真实支付前不显示已支付或自动开通。

## 验收原则

- 代码提交、CI 测试、Debug APK、正式签名安装包和真机验收分开记录。
- CI 成功不代表各目标设备已真机验证。
- Debug APK 不是正式发布包。
- 仅使用用户拥有或获授权的接口/内容；外来配置中的脚本、spider、JAR 等只作为非执行数据处理。
- 任何空或无效资源响应不得覆盖最近一次成功缓存；刷新先验证完整结果再事务性替换。
- 每个里程碑记录变更文件、测试结果、限制和下一步。


## 开发记录补充（2026-12-09）

- 复核 CI Run #62（提交 `50a33e1`）：Flutter 环境、依赖解析、静态分析通过；单一 Widget 测试仍在 `scrollUntilVisible` 内因 Scrollable Finder 未解析到元素而失败，导致 Android Debug APK 构建跳过。
- 进一步确认失败位置在测试工具的滚动目标解析（`WidgetController.dragUntilVisible`），不是 M3U 解析、频道元数据或协议标记断言。今日改为直接拖动带稳定 Key 的频道 ListView，继续验证懒加载频道及非 HTTPS 标记；等待新 CI 复验。
- 本次只修改测试，不改变频道 UI、URL 请求行为或播放器能力；未进行本地 Flutter 运行或真机验证。


## 开发记录补充（2026-12-10）

- 复核 CI Run #63（提交 `3f3de2e`）：Flutter 环境、依赖解析、静态分析通过；Widget 测试仍失败，Android Debug APK 未构建。
- 重新审视失败测试目标：该用例只有 3 个频道，却通过手势强制滚动 `DraggableScrollableSheet` 内的 ListView；这把协议标签展示测试耦合到父级可拖动面板与子列表的手势仲裁。
- 今日移除不必要的拖动步骤，直接在打开频道分组后验证三个频道、HTTPS 与非 HTTPS 标签。测试仍检查用户可见的安全提示，不改变生产 UI 或网络行为。
- 本次提交后等待 CI 复验；未在本地运行 Flutter，不宣称测试或 APK 构建通过。


## 开发记录补充（2026-12-12）

- 新增影视站点目录 API 预览：在资源目录中点击具备 HTTPS API 地址的站点，会通过既有 `TvBoxSiteApiClient` 请求第一页（`ac=list&pg=1`），并使用既有响应解析器展示标题、年份、分类和备注。
- API 地址缺失或不是 HTTPS 时拒绝请求；网络层继续执行超时、重定向降级阻断、响应体大小限制和 JSON 结构校验。
- 目录响应只作为影视元数据展示；本次没有请求详情、解析播放地址、执行 spider/JAR/远程脚本，也没有加载未知插件。
- 本次变更文件：`lib/screens/catalog_screen.dart`。提交：`42bd03b`（随后布局约束修正）。
- 本次代码已推送到 `flutter-independent`；自动 CI 正在等待/运行，尚不能宣称本里程碑测试或 APK 构建通过。未进行本地 Flutter SDK 编译或真机验证。
- 下一步：核查 CI；通过后增加分类选择与关键词搜索参数映射的单元/集成测试，再实现详情元数据请求。播放地址仍保持惰性数据，直至独立安全校验与播放器方案完成。


## 最近验证（2026-12-13）

- 复核 2026-12-12 站点目录 API 预览提交对应 CI Run #68（run ID：48921831019）：Flutter 环境准备和依赖解析通过；静态分析失败，单测与 Android Debug APK 构建因此跳过。
- 失败原因已从完整 job log 精确定位：`lib/screens/catalog_screen.dart:396` 将非 const 的 `TvBoxSiteApiClient` 构造函数写成 const 调用（`const_with_non_const`）。
- 已在独立分支移除该处错误的 const，修复提交 `683c3aa`。等待该修复提交触发的 CI 复验；当前不宣称测试或 APK 构建通过。
- 本次未改动 `resource-hub`、生产 JSON 或主分支；未执行本地 Flutter 编译或设备测试。


## 最近验证（2026-12-14）

- 复核修复提交 `683c3aa458ec211ee0892cb101e245b2dd0683db` 对应 GitHub Actions Run #69（run ID：49056083333）：Flutter 3.50.0 环境准备、Android 构建环境检查、平台 wrapper 生成、依赖解析、静态分析、完整单元/Widget 测试、Android Debug APK 构建和 artifact 上传全部成功。
- Run #69 的唯一 job `150896371272` 所有步骤均为 completed/success；产物 `youhuyan-flutter-independent-debug-apk` 已上传，约 93.35 MB，artifact ID `16651442495`，有效期至 2026-12-27（GitHub 显示）。
- 该产物是未签名 Debug APK，仅用于开发验证；没有完成签名、真机安装/播放验收，不是正式发行包。
- 本次复核确认 2026-12-13 修复的站点目录 API 页面已通过 CI 静态分析和测试门禁。当前目录弹窗仅请求 `ac=list&pg=1` 并展示第一页元数据；分类筛选、关键词远程搜索、翻页和详情/播放链路仍未完成。
- 未改动 `resource-hub`、生产 JSON 或主分支；本次没有本地 Flutter SDK/设备环境，未进行本地编译或真机验证。

## 最近开发（2026-12-16）

- 已在站点预览对话框接入 API 分类选择、关键词搜索和分页：分类使用 `t`，搜索使用 `wd`，页码使用 `pg`；分类或关键词变化时重置到第一页。
- 复用受控 HTTPS API 客户端，原 URL 查询参数继续保留；目录结果仍仅展示元数据，不触发播放地址。
- 代码提交：`a4e438962e423328562631066bf3d66969feaeea`。该提交的 push workflow 查询目前未返回运行记录，CI 状态待核查；未在本地编译或真机测试。
- 开发日志：`docs/development-log/2026-12-16.md`。


## 最近验证与修复（2026-12-17）

- 核查 2026-12-16 分类/搜索/分页提交 `a4e4389` 对应 CI Run #71（run ID：49700431508）：Flutter 环境准备、依赖解析通过；静态分析因 `lib/screens/catalog_screen.dart:444` 使用已弃用的 `DropdownButtonFormField.value` 而失败，单测与 Android Debug APK 构建被跳过。
- 已将该字段改为 `initialValue`，并使分类控件 Key 随当前选中分类变化，避免 FormField 保留旧选择状态。修复提交：`329d6ae6c4bbcc3ab42d298a1d5e9ae373e48af4`。
- 修复提交已推送；新 CI 尚未完成，不能标记为通过。未在本地运行 Flutter SDK，也未进行设备测试。
- 下一步：核查修复后的 CI；通过后为分类切换、搜索和分页补充 Widget 测试，并推进详情元数据请求。


## 最近验证与修复（2026-12-18）

- 复核分类控件修复提交 `329d6ae6` 对应 CI Run #72（run ID：49957958869）：Flutter 环境、依赖解析和静态分析全部通过；单元测试有 1 项失败，Android Debug APK 构建因此跳过。
- 失败不是生产 API 客户端问题，而是新增测试夹具用 `http.Response(String,...)` 默认 Latin-1 编码承载中文 JSON，触发 `Invalid argument (string): Contains invalid characters`。
- 已在测试响应中明确添加 `content-type: application/json; charset=utf-8`，修复提交 `8ebee54173d76b2cacecf3d3517db282f422f54c`。仅修改测试夹具，不改变生产代码或网络行为。
- 新提交的 CI 结果待确认；当前不能宣称完整测试或 APK 构建通过。
- 下一步：核查新 CI；通过后增加分类/搜索/分页 Widget 状态测试，再接入影视详情元数据请求。


## 最近验证（2026-12-19）

- 复核测试夹具修复提交 `8ebee54173d76b2cacecf3d3517db282f422f54c` 对应 GitHub Actions Run #73（run ID：50212759808）：Flutter 3.50.0、Android 环境准备、依赖解析、静态分析、完整测试、Android Debug APK 构建和 artifact 上传全部成功。
- Run #73 的 job `154861054670` 所有步骤均 completed/success；这是 CI 开发构建，不代表真机安装或播放验收。
- 复核 `lib/screens/catalog_screen.dart`：分类选择、关键词提交、分页按钮、请求失败重试和空结果状态已在站点预览对话框中实现；目前仍是目录元数据预览，列表条目尚未连接详情页面，未调用播放地址。
- 复核 `test/services/tvbox_site_api_client_test.dart`：HTTPS、查询参数保留、中文关键词、分页、重定向限制、状态码、响应大小、JSON 结构和超时均有网络层测试。当前尚无独立的目录预览 Widget 测试文件。
- 本次只更新路线图和开发日志；未改动 `resource-hub`、生产 JSON 或 `main` 分支。没有本地 Flutter SDK/设备环境，未进行本地编译或真机测试。
- 下一步：为目录预览对话框抽离可注入 API client 并补 Widget 测试；随后接入详情元数据请求。播放地址继续作为惰性数据，需独立安全验证后才可进入播放器。


## 开发记录补充（2026-12-21）

- 检查当前分支 `flutter-independent`、路线图、目录页面、TVBox API 客户端及网络层测试。确认站点预览对话框原先直接在内部创建 `TvBoxSiteApiClient`，使页面测试难以注入确定性的模拟 HTTP 客户端。
- 已为 `CatalogScreen` 增加可选 `siteApiClient` 注入点，并将同一客户端传入站点预览对话框；对话框现在通过注入实例请求目录，不再自行创建网络客户端。
- 代码提交：`f41fa3d8d30998ada056b383187a043a7746cd53`。本次只修改 `lib/screens/catalog_screen.dart`，未改动网络安全策略、播放行为、生产配置、`resource-hub` 或主分支。
- 验证边界：本次没有本地 Flutter SDK 环境，尚未运行 dart format、flutter analyze、测试或构建；本提交对应 CI 尚待检查。因此本里程碑仅确认代码提交成功，不能标记为编译/测试通过。
- 下一步：基于注入点为目录预览补充可重复的 Widget 测试（搜索提交、分类选择、分页、错误重试、空结果），然后实现条目详情页。播放 URL 仍保持惰性数据，必须经独立安全验证后才可交给播放器。


## 最近验证（2026-12-22）

- 查询 flutter-independent 上目录 API 注入提交 f41fa3d8d30998ada056b383187a043a7746cd53 的 push workflow，确认 GitHub Actions Run #74（run ID：50717265001）状态为 completed、结论为 success。
- 该结果验证了提交后的 CI 流水线；本次没有新的代码改动，也没有将 CI 成功扩大解释为真机测试或详情/播放链路验收。
- 复核 TvBoxSiteApiClient：构造函数支持注入 http.Client Function()，可用 MockClient 编写确定性网络测试；fetchDetail 已存在，但目录条目当前尚未连接详情 UI。
- 下一步：用可注入客户端补目录预览 Widget 测试（初始加载、搜索、分类、分页、错误重试、空结果），通过后再连接详情请求。播放 URL 继续保持惰性数据。

## 开发记录补充（2026-12-23）

- 在现有 TVBox 详情 API 客户端测试中新增独立用例，验证详情请求必须以 HTTPS 发出、保留用户配置中的既有 token 查询参数，并正确发送 `ac=detail` 与 `ids`。
- 测试响应只使用虚构的授权测试域名和媒体地址；播放 URL 仍只作为惰性字符串断言，不发起媒体请求、不启动播放器。
- 测试代码提交：`53cae700ea9d2feb371f2adeb9a40e5fedcb79cf`。本次仅新增网络层测试，不改动生产请求逻辑、用户配置或 resource-hub。
- 该提交的 CI 结果需以 GitHub Actions 实际运行状态为准；本次没有本地 Flutter SDK/设备环境，未执行本地测试、编译或真机验证。
- 当前详情解析模型和 `fetchDetail` 已有基础测试；仍未完成目录条目点击到详情 UI 的连接。下一步应先核验本提交 CI，再实现详情页面并补充 Widget 测试。


## 最近验证（2026-12-24）

- 核查 `flutter-independent` 最新提交：`53cae700ea9d2feb371f2adeb9a40e5fedcb79cf`（详情 API 请求参数测试）。分支头仍为 `0a68467c`，其父提交为该测试提交。
- GitHub Actions Run #75（run ID：`51226656357`）已于 2026-12-23 完成，结论 `success`。唯一 job 的 Flutter 3.50.0 环境准备、Android 构建环境检查、平台 wrapper 生成、依赖解析、静态分析、单元测试、未签名 Android Debug APK 构建及 artifact 上传步骤均成功。
- Run #75 artifact：`youhuyan-flutter-independent-debug-apk`，93,420,868 bytes，artifact ID `17618089928`，到期时间 2027-01-06 02:23 UTC；SHA-256 `8fd442655f1d68b10bc01cc2ebfe5599e4d5ac682647b19b148e4cb508a3650b`。这是未签名开发包，不是正式发行包，未进行真机安装或播放验收。
- 复核 `lib/screens/catalog_screen.dart`：站点预览已显示分类下拉、搜索提交、分页、错误重试与空结果；影视条目目前仍只是 ListTile，没有 onTap 详情导航。底部提示也明确说明尚未请求详情或打开播放地址。因此详情 UI/目录点击链路仍未完成，不能把详情 API 测试等同于详情页面完成。
- 当前 CI 固定使用 Flutter 3.50.0。公开发布信息显示 Flutter 3.50.4 于 2026-12-21 发布，包含 Dart 3.14.4；本次不直接升级 CI，先保留已验证基线，后续单独开兼容性变更验证 3.50.4。
- 本次只更新工程文档；未修改 `resource-hub`、生产 JSON 或 `main` 分支。无本地 Flutter SDK/设备环境，未执行本地测试、编译或真机验证。
- 下一步：为目录预览增加独立 Widget 测试，然后实现影片条目点击→详情页面；播放 URL 在单独安全验证完成前继续保持惰性数据。


## 最近开发（2026-12-26）

- Run #77（run ID `51708565927`）已完成且 success：Flutter 3.50.0、静态分析、完整测试、Android Debug APK 构建及 artifact 上传均通过。
- 详情弹窗已连接目录条目点击；今日新增独立 Widget 测试文件 `test/screens/tvbox_media_detail_dialog_test.dart`，使用 MockClient 和 `.invalid` 测试域名，不访问真实媒体资源。
- 测试覆盖详情元数据显示、HTTPS 与 token 参数、播放 URL 不显示/不请求、服务端错误后的重试。
- 测试提交 `de215231203c84079d241179f75bd3e65800641a`；该提交 CI 待运行/核查。
- 本次未执行本地 Flutter 工具链或真机测试；未修改 `resource-hub`、生产 JSON 或 `main`。


## 最近验证与修复（2026-12-27）

- 核查独立分支头为 `18e559249c79814f19cb3e1cf4ce004e7fba3f95`，Run #78（run ID：`51886719694`）已完成但结论 failure。环境准备和依赖解析通过；静态分析因测试文件导入弃用的 `package:flutter/material.dart` 失败，单测和 APK 构建被跳过。
- 已将 `test/screens/tvbox_media_detail_dialog_test.dart` 的导入替换为项目已有依赖 `package:material_ui/material_ui.dart`。修复提交：`4bd33f2e6ef15af8325b7bc804c978bd81841737`。本次仅改测试文件和开发文档，不改详情 UI、网络行为或播放策略。
- 修复提交的 CI 结果待核查；无本地 Flutter SDK/真机，不宣称本地编译或设备验收。
- 下一步：验证修复提交的静态分析、完整测试和 Android Debug APK；再补目录预览 Widget 测试。
