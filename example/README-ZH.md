# AtomicXCore API Examples · Flutter

[English](README.md) | 简体中文

使用自带 Dart 3.11.5 或更高 3.x 版本的 Flutter，示例依赖 `atomic_x_core 5.4.0+2`。iOS 15+ 需要 Xcode 和 CocoaPods。Android 7.0+（API 24）需要 JDK 17、Android SDK 36 和 ARM 设备。

## 运行示例

1. 在 [TRTC 控制台](https://console.trtc.io/app) 创建应用并开通直播服务。
2. 在 [GenerateTestUserSig.dart](lib/debug/GenerateTestUserSig.dart) 中填写应用 ID 和密钥 (`sdkAppID` / `secretKey`).
3. 从仓库根目录执行以下命令。使用 iOS 真机时，在 Xcode 中设置开发团队和 Bundle ID。

   ```sh
   cd example
   flutter pub get
   flutter run
   ```

> 不要提交填入的凭证。示例仅为测试在本地生成 [UserSig](https://trtc.io/document/35166)，正式业务请由服务端签发。

## 体验直播

在两台设备上使用同一应用下的不同用户 ID 登录。第一台打开「主播开播」，允许摄像头和麦克风权限后开播。第二台打开「观看直播」，输入相同的房间 ID。体验连麦时，两端分别进入「主播连麦管理」和「观众连麦」。

## 基础示例

- [主播开播](lib/basic/start_live/start_live_page.dart)
- [获取直播列表](lib/basic/live_list/live_list_page.dart)
- [观看直播](lib/basic/watch_live/watch_live_page.dart)
- [主播连麦管理](lib/basic/co_guest_host/host_co_guest_management_panel.dart)
- [观众连麦](lib/basic/co_guest_audience/audience_co_guest_page.dart)
## 进阶示例

- [主播连线](lib/advanced/co_host/co_host_panel.dart)
- [主播 PK](lib/advanced/pk/battle_panel.dart)
- [音视频设备控制](lib/advanced/device_control/device_control_page.dart)
- [基础美颜](lib/advanced/basic_beauty/basic_beauty_page.dart)
- [音效与耳返](lib/advanced/audio_effect/audio_effect_panel.dart)
- [背景音乐](lib/advanced/background_music/background_music_panel.dart)
- [评论收发](lib/advanced/barrage/barrage_panel.dart)
- [点赞](lib/advanced/like/like_panel.dart)
- [礼物收发](lib/advanced/gift/gift_page.dart)
- [观众管理](lib/advanced/audience_management/audience_management_panel.dart)
- [直播状态与统计](lib/advanced/live_statistics/live_statistics_panel.dart)

[lib/app](lib/app/) 负责登录与导航。 [lib/common](lib/common/) 包含公共视图、设备控制和生命周期辅助代码。
