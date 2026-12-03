# 尤湖沿影视在线目录

本目录是「尤湖沿影视」专属的在线目录配置。目录内容以 JSON 文本发布，修改后客户端可在联网时重新获取，不需要为了目录内容变化重新安装 APK。

## 在线地址

`https://raw.githubusercontent.com/huqingci1234/youhuyan-media-app/youhuyan-fongmi-legal-dev/catalog/catalog.json`

## 当前字段

- `schemaVersion`：目录结构版本
- `version`：目录内容版本；每次发布内容时递增
- `updatedAt`：最后更新时间
- `announcement`：公告
- `community`：QQ群平台、群名、群号
- `categories`：展示分类
- `entries`：资源或配置入口列表

## 安全约定

- 只发布拥有合法使用权的资源或配置地址。
- 目录只提供 JSON 数据，不下发或执行远程脚本、JAR、APK、动态代码。
- 客户端应校验 JSON 结构，保留上次成功读取的本地缓存；网络失败时不清空已有数据。
- 添加或修改目录内容后递增 `version` 并更新 `updatedAt`。

目前 `entries` 为空，不会预置第三方影视源或直播源。
