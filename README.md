# 尤湖沿影视

「尤湖沿影视」是基于 [FongMi/TV](https://github.com/FongMi/TV) 开源项目进行二次开发的 Android 播放器，提供手机端与 Android TV 端构建。

## 开源来源与致谢

本项目基于 FongMi/TV，感谢 **FongMi 及所有项目贡献者** 的开发与维护。

- 原项目地址：https://github.com/FongMi/TV
- 原项目许可证：GNU GPL v3.0
- 本项目许可证：GNU GPL v3.0
- 第三方声明与修改记录：[THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md)
- 完整许可证：[LICENSE.md](LICENSE.md)

本项目是独立的二次开发版本，不代表原作者对本项目作出背书。修改版本的分发将同时提供对应源代码并遵守 GPL-3.0。

## 默认配置

首次安装不预置影视点播接口、直播源或第三方资源目录。用户可自行导入有权使用的配置。运行时模块或脚本的导入应由用户主动选择，并确认来源及安全风险。

## 构建

- Android 最低版本：Android 7.0（API 24）
- 手机端：`./gradlew assembleMobileDebug`
- TV 端：`./gradlew assembleLeanbackDebug`

GitHub Actions 会在本分支推送或手动触发时构建手机端与 TV 端调试 APK。调试 APK 仅用于测试，不等同于正式签名发布版。
