# AtomicXCore API Examples · Flutter

English | [简体中文](README-ZH.md)

Use Flutter with Dart 3.11.5 or later in the 3.x series and `atomic_x_core 5.4.0+2`. For iOS 15+, install Xcode and CocoaPods. For Android 7.0+ (API 24), use JDK 17, Android SDK 36 and an ARM device.

## Run the app

1. Create an application with live streaming enabled in the [TRTC console](https://console.trtc.io/app).
2. Set [GenerateTestUserSig.dart](lib/debug/GenerateTestUserSig.dart) to use your application ID and secret key (`sdkAppID` / `secretKey`).
3. From the repository root, run the following commands. For a physical iOS device, set your signing team and bundle ID in Xcode.

   ```sh
   cd example
   flutter pub get
   flutter run
   ```

> Keep credentials out of version control. This sample generates a [UserSig](https://trtc.io/document/35166) locally for testing. In production, generate it on your server.

## Try a live stream

Sign in on two devices with different user IDs in the same app. On the first device, open **Start a live stream**, allow camera and microphone access and start streaming. On the second, open **Watch a live stream** and enter the same room ID. For guest requests, pair **Manage guest requests** with **Join as a guest**.

## Basics

- [Start a live stream](lib/basic/start_live/start_live_page.dart)
- [List live streams](lib/basic/live_list/live_list_page.dart)
- [Watch a live stream](lib/basic/watch_live/watch_live_page.dart)
- [Manage guest requests](lib/basic/co_guest_host/host_co_guest_management_panel.dart)
- [Join as a guest](lib/basic/co_guest_audience/audience_co_guest_page.dart)
## Advanced

- [Connect two hosts](lib/advanced/co_host/co_host_panel.dart)
- [Start a PK battle](lib/advanced/pk/battle_panel.dart)
- [Control camera and microphone](lib/advanced/device_control/device_control_page.dart)
- [Adjust beauty effects](lib/advanced/basic_beauty/basic_beauty_page.dart)
- [Set audio effects and ear monitoring](lib/advanced/audio_effect/audio_effect_panel.dart)
- [Play background music](lib/advanced/background_music/background_music_panel.dart)
- [Send and receive comments](lib/advanced/barrage/barrage_panel.dart)
- [Send likes](lib/advanced/like/like_panel.dart)
- [Send and receive gifts](lib/advanced/gift/gift_page.dart)
- [Manage viewers](lib/advanced/audience_management/audience_management_panel.dart)
- [Monitor stream statistics](lib/advanced/live_statistics/live_statistics_panel.dart)

[lib/app](lib/app/) handles sign-in and navigation. [lib/common](lib/common/) contains shared views, device controls and lifecycle helpers.
