# 域校屿学生端 · Android 与 Wear OS / Student App for Android and Wear OS

[中文](#中文) · [English](#english)

---

## 中文

手机应用使用 Flutter（`lib/main.dart`），手表应用是同一 Android 工程下的原生 `android/wear/` 模块，使用 Compose for Wear OS Material 3。两个 APK 的包名均为 `com.campura.one.campura_one_student`，但手表有独立版本号和手表设备限定。当前手表可独立联网使用。

按商业转型规划，学生 Android 端是优先评估的现有资产：是否补齐 Android 能力或改用 PWA，按试点学校的设备条件决定。

## 学校定制构建

手机端与手表端都从学校构建配置读取 HTTPS 根地址，**源码中没有官方或其他学校服务器的回退地址**。缺失或非法配置时显示错误，不发起业务请求。

手机端：

```sh
flutter test
flutter build apk --debug --dart-define=CAMPURA_API_BASE_URL=https://school.example.edu
```

高德 Key 需通过 `--dart-define=AMAP_ANDROID_KEY=...` 注入，不能提交。缺少或非法学校地址时，手机显示配置错误且不进入演示界面。手机 debug APK 位于 `build/app/outputs/flutter-apk/app-debug.apk`。

手表构建从 `android/` 执行：

```sh
JAVA_HOME=/path/to/jdk17 ./gradlew :wear:testDebugUnitTest :wear:assembleDebug
```

本机账户配置放在被 Git 忽略的 `android/wear.local.properties`：

```properties
wear.apiBaseUrl=https://school.example.edu
wear.userName=（本机账户名）
wear.password=（本机密码）
```

也可通过 `CAMPURA_API_BASE_URL`、`CAMPURA_WEAR_USER` 和 `CAMPURA_WEAR_PASSWORD` 环境变量构建。地址必须是仅含 HTTPS 域名的根地址。手表 debug APK 位于 `build/wear/outputs/apk/debug/wear-debug.apk`。

手机与手表 debug 包使用同一包名和 debug 签名，分别安装到不同类型设备。**正式签名与发布版本号需要在发布前统一配置。** 构建值会进入 APK，不能用于公开分发；不要把该文件、构建产物或凭据写入仓库。

## 手机端现状

- Material 3 界面，使用 Android 壁纸动态色，支持浅色与深色。
- 首页磁贴、课表与校历、通知、广告、促销、店铺与商品、搜索，以及高德地图接入点。
- **当前使用本地演示身份与演示内容**：手机端尚未实现学生登录，也没有连接已认证的学生资料、正式课表/通知与在线目录搜索。演示数据必须明确标注为演示。
- 高德 SDK 只在应用内披露并取得同意后初始化；缺少 Key 时地图显示配置状态。

## 手表功能

- 首页提供课表与校历入口；课表有列表、日、周总览、月视图，校历有列表、日、月视图。
- 日期切换、日期选择、回到今天、事项详情与手动刷新；右滑返回，表冠滚动列表。
- 登录后根据学生资料中的学校、校区、院系和班级范围获取现有 PHP 接口返回的 ICS。401 最多重新认证一次；会话只留在内存。
- 成功数据保存在手表本地；启动先读缓存再刷新，回到前台超过五分钟刷新。请求失败保留上次成功内容与更新时间。
- 手表缓存 schema 2 同时绑定账号和学校源，不同服务器之间不会复用数据。

未来登录：Android 手机完成登录后，用 Wear OS Data Layer 向手表同步会话和退出状态；取不到有效手机会话时再加入扫码授权。**当前未实现这两步，也没有新的服务端接口。**

## 本地验证

2026-12-08：学校 URL 校验和跨服务器缓存隔离已加入。`flutter test` 通过 19 项手机测试，`dart analyze lib test` 无提示，手机和 Wear OS 的学校定制 debug APK 均构建成功。历史 Wear OS 6 模拟器验收仍适用，但**学校定制包的真机、签名、安装和升级尚未验收**。

如果 Flutter 分析因中文父路径崩溃，可通过指向本目录的临时 ASCII 符号链接运行命令。

## 许可

本仓库适用 [LICENSE](LICENSE)（源码公开许可 v1.0）。为保证项目正常开发与协作，当前暂时使用该自定义许可：源码公开可见，便于开发、评审与教学演示；版权归 Lin Shay（LShayc1owN）所有，目的在于防止他人冒名顶替或挪用本项目及 Codex 协助产出的劳动成果。商业使用、生产部署与再分发需另行取得书面授权。

- [AUTHORS.md](AUTHORS.md) — 作者与贡献声明
- [GOVERNANCE.md](GOVERNANCE.md) — 项目治理与对外代表权
- [HISTORICAL_RIGHTS.md](HISTORICAL_RIGHTS.md) — 历史版本权利声明与提交清单

---

## English

The phone app is Flutter (`lib/main.dart`); the watch app is the native `android/wear/` module in the same Android project, using Compose for Wear OS Material 3. Both APKs use package name `com.campura.one.campura_one_student`, but the watch has its own version code and watch-device restriction. The watch can currently use the network independently.

Under the commercial transition plan the student Android app is the existing asset evaluated first: whether to complete Android capability or switch to a PWA depends on pilot schools' device conditions.

## School-specific builds

Both phone and watch read the HTTPS root from school build configuration, and **the source contains no fallback to official or other schools' servers**. Missing or invalid configuration shows an error and issues no business request.

Phone:

```sh
flutter test
flutter build apk --debug --dart-define=CAMPURA_API_BASE_URL=https://school.example.edu
```

The AMap Key must be injected through `--dart-define=AMAP_ANDROID_KEY=...` and never committed. With a missing or invalid school address the phone shows a configuration error and does not enter the demo UI. The phone debug APK is at `build/app/outputs/flutter-apk/app-debug.apk`.

The watch build runs from `android/`:

```sh
JAVA_HOME=/path/to/jdk17 ./gradlew :wear:testDebugUnitTest :wear:assembleDebug
```

Local account configuration goes in the Git-ignored `android/wear.local.properties`:

```properties
wear.apiBaseUrl=https://school.example.edu
wear.userName=(local account name)
wear.password=(local password)
```

You can also build with the `CAMPURA_API_BASE_URL`, `CAMPURA_WEAR_USER` and `CAMPURA_WEAR_PASSWORD` environment variables. The address must be a root URL containing only an HTTPS domain. The watch debug APK is at `build/wear/outputs/apk/debug/wear-debug.apk`.

Phone and watch debug packages share a package name and debug signature and install on different device types. **Release signing and release version codes must be configured consistently before release.** Build values end up inside the APK, so they cannot be used for public distribution; never commit that file, build artifacts or credentials.

## Phone status

- Material 3 UI with Android wallpaper dynamic colour, supporting light and dark.
- Home tiles, class schedule and academic calendar, notices, advertisements, promotions, shops and products, search, and an AMap integration point.
- **The phone currently uses a local demo identity and demo content**: student login is not implemented, and authenticated student profile, official schedules/notices and online catalogue search are not connected. Demo data must be visibly labelled as demo.
- The AMap SDK initialises only after in-app disclosure and consent; without a Key the map shows a setup state.

## Watch features

- Home offers class schedule and academic calendar entries; the schedule has list, day, week overview and month views, and the calendar has list, day and month views.
- Date switching, date picking, back to today, item detail and manual refresh; swipe right to go back and use the crown to scroll lists.
- After sign-in it fetches ICS from the existing PHP endpoints using the school, campus, department and class scope in the student profile. A 401 re-authenticates at most once, and the session stays in memory only.
- Successful data is stored locally on the watch; startup reads the cache before refreshing, and returning to the foreground for more than five minutes triggers a refresh. A failed request keeps the last successful content and its update time.
- Watch cache schema 2 binds both account and school origin, so data is never reused across servers.

Future login: after the Android phone signs in, use the Wear OS Data Layer to sync session and sign-out state to the watch; if no valid phone session is available, add QR authorization. **Neither step is implemented and there is no new server endpoint.**

## Local verification

2026-12-08: school URL validation and cross-server cache isolation were added. `flutter test` passes 19 phone tests, `dart analyze lib test` reports no issues, and both the phone and Wear OS school-specific debug APKs build. The historical Wear OS 6 emulator acceptance still applies, but **real-device, signing, installation and upgrade of the school-specific packages have not been accepted**.

If Flutter analysis crashes because of the Chinese parent path, run commands through a temporary ASCII symlink to this directory.

## License

This repository is covered by [LICENSE](LICENSE) (source-available license v1.0). To keep development and collaboration working, this custom license is used for now: the source is publicly visible for development, review and teaching demonstrations, while copyright remains with Lin Shay (LShayc1owN). The purpose is to prevent others from falsely claiming or appropriating the work of this project and of the Codex-assisted output. Commercial use, production deployment and redistribution require separate written authorization.

- [AUTHORS.md](AUTHORS.md) — authorship and contribution statement
- [GOVERNANCE.md](GOVERNANCE.md) — governance and external representation
- [HISTORICAL_RIGHTS.md](HISTORICAL_RIGHTS.md) — historical rights and commit register
