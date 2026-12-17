# atomic_x_core

English | [简体中文](https://github.com/Tencent-RTC/AtomicXCore_Flutter/blob/main/README-ZH.md)

Build live streaming, voice rooms, conferences, calls and chat into a Flutter application without
building a signaling system or media services of your own. `atomic_x_core` provides prebuilt
capabilities for these scenarios — host streaming, audience playback, co-guest interaction, gifts,
participant management, voice-room seat features, multi-person conferences and audio/video calls —
ready to use out of the box.

- **Live** — Live list, push and playback, audience co-guest, cross-room host connection, PK battles, barrage, likes, gifts and live statistics.
- **Voice lounge** — Multi-user voice interaction, seat management, seat invitations and background music.
- **Conference** — Creating, joining and scheduling conferences, participant management and member video layout.
- **Call** — Audio / video calls, call history and offline push customization.
- **Chat** — Conversation management, all message types (text, image, audio, video, file, quotes), contacts, groups and global search.

## Table of contents

- [Get started](#get-started)
  - [Requirements](#requirements)
  - [Install](#install)
- [Platform support](#platform-support)
- [Core concepts](#core-concepts)
  - [Global and session capabilities](#global-and-session-capabilities)
  - [Operation feedback](#operation-feedback)
  - [State and events](#state-and-events)
- [Examples](#examples)
  - [Before you start](#before-you-start)
    - [Activate the service](#activate-the-service)
    - [Generate a UserSig](#generate-a-usersig)
    - [Log in and handle session events](#log-in-and-handle-session-events)
  - [Live](#live)
    - [Live push](#live-push)
    - [Live watching](#live-watching)
    - [Switch the layout template](#switch-the-layout-template)
    - [Send barrage, likes and gifts](#send-barrage-likes-and-gifts)
    - [Manage audience and members](#manage-audience-and-members)
    - [Co-guest, co-host and PK](#co-guest-co-host-and-pk)
  - [Voice lounge](#voice-lounge)
    - [Create a voice lounge](#create-a-voice-lounge)
    - [Invite to a seat and manage seats](#invite-to-a-seat-and-manage-seats)
  - [Chat](#chat)
    - [Send and load chat messages](#send-and-load-chat-messages)
    - [Load the conversation list](#load-the-conversation-list)
    - [Manage contacts and groups](#manage-contacts-and-groups)
    - [Search users, groups and messages](#search-users-groups-and-messages)
  - [Conference](#conference)
    - [Create and join a conference](#create-and-join-a-conference)
    - [Render a participant](#render-a-participant)
    - [Schedule a conference](#schedule-a-conference)
  - [Common capabilities](#common-capabilities)
    - [Apply beauty effects](#apply-beauty-effects)
    - [Set audio effects](#set-audio-effects)
    - [Screen sharing](#screen-sharing)
    - [Play background music](#play-background-music)
    - [Adjust volume and switch devices](#adjust-volume-and-switch-devices)
- [Handling errors](#handling-errors)
- [Desktop media mixing](#desktop-media-mixing)
- [Resources](#resources)
- [License](#license)
- [Recommended resources](#recommended-resources)
- [Contact us](#contact-us)

## Get started

### Requirements

| Item | Requirement |
| --- | --- |
| Dart / Flutter | Dart `>=3.4.3 <4.0.0`, Flutter `>=3.3.0` |
| Platforms | Android `minSdk 21` (`compileSdk 34`), iOS 12.0+, macOS 11.0+, Windows (x64, Windows 10/11), OHOS (HarmonyOS 5.0.2(14)+) |

### Install

```sh
flutter pub add atomic_x_core
```

Or add it to `pubspec.yaml` manually (use the latest version from [pub.dev](https://pub.dev/packages/atomic_x_core)):

```yaml
dependencies:
  atomic_x_core: ^5.4.0+1  # or the latest version on pub.dev
```

## Platform support

| Platform | Android | iOS | Harmony | macOS | Windows |
| --- | --- | --- | --- | --- | --- |
| Supported | ✓ | ✓ | ✓ | ✓ | ✓ |

## Core concepts

### Global and session capabilities

Some capabilities share a single instance across the entire app, such as sign-in, devices, beauty,
audio effects and the live list. Others belong to a single live stream, voice room or conference and
are obtained with that session's ID — for example, barrage for one live stream or participants for
one conference. Requesting the same ID twice returns the same instance, and the state of each
session remains independent.

```dart
final devices = DeviceStore.shared;              // app-wide
final barrage = BarrageStore.create(liveID);     // belongs to this live stream
final participants = RoomParticipantStore.create(conferenceID); // belongs to this conference
```

`AtomicPlayer()`, `VoiceLounge()` and chat helpers create a new instance on each call; live and
conference helpers are retained per ID until the session ends.

### Operation feedback

Each API call returns an operation result. Use `isSuccess` to determine whether it succeeded, and
use `errorCode` and `errorMessage` to diagnose failures. Some results also carry the requested
data, such as `liveInfo` for live details or `data` and `cursor` for a paged list.

```dart
final result = await LiveListStore.shared.fetchLiveList(cursor: '', count: 20);
if (!result.isSuccess) {
  print('code=${result.errorCode}, message=${result.errorMessage}');
}
```

These methods do not provide an `onError` callback parameter. For the few calls that report
errors through listeners, see [Handling errors](#handling-errors).

### State and events

State is exposed as `ValueListenable` fields on `state` (or on getters such as `giftState`
and `barrageState`), so it works directly with `ValueListenableBuilder`:

```dart
final player = AtomicPlayer();

ValueListenableBuilder<int>(
  valueListenable: player.state.totalViewerCount,
  builder: (context, count, child) => Text('$count viewers'),
);
```

Related APIs:

| Need | Use |
| --- | --- |
| Observe state changes | `ValueListenableBuilder`, or `addListener` / `removeListener` |
| One-shot business events | `PlayerListener`, `PusherListener`, `LiveAudienceListener` … |
| Event streams | `loginEventStream`, `groupEventStream`, `messageEventStream` |

One-shot events are delivered through listener objects: `AtomicPlayer`, `AtomicPusher`,
`VoiceLounge` and `CallStore` register them with `addListener` / `removeListener`, while the
other stores use an `addXxxListener` / `removeXxxListener` pair.

## Examples

The snippets below assume the package has been imported:

```dart
import 'package:atomic_x_core/atomicxcore.dart';
```

### Before you start

#### Activate the service

Signing in needs an `sdkAppID` and a SecretKey. Follow
[Activate the service](https://trtc.io/zh/document/60033?platform=ios&product=live&menulabel=uikit)
to create an application and get both values.

#### Generate a UserSig

`login` does not take the SecretKey directly; it takes a `userSig`, a signature computed from
`sdkAppID`, `userID` and the SecretKey.

| Stage | How to generate |
| --- | --- |
| Debugging | Use the UserSig tool in the TRTC console, or generate it locally like `_generateTestUserSig` in the example code |
| Production | Generate it on your server and deliver it to the client; keep the SecretKey on the server only |

For the algorithm, see [Secure authentication with userSig](https://trtc.io/document/35166).

#### Log in and handle session events

Listen to `loginEventStream` before calling `login` so no event is missed, and cancel the
subscription with `subscription.cancel()` when it is no longer needed:

```dart
final subscription = LoginStore.shared.loginEventStream.listen((event) {
  switch (event) {
    case LoginEvent.kickedOffline:
      navigateToLoginPage(); // your login page
      break;
    case LoginEvent.loginExpired:
      refreshUserSigAndLogin(); // your userSig refresh
      break;
  }
});

await LoginStore.shared.login(
  sdkAppID: 1400000000,
  userID: 'alice',
  userSig: '<userSig>', // generated by your server
);
```

### Live

#### Live push

The host opens the microphone and camera, binds a preview view with `setView`, and then calls
`startPush`. It is recommended to create the view after sign-in so that the preview is bound to the
signed-in user.

```dart
final view = AtomicLiveWidget(
  controller: AtomicLiveController.create(AtomicLiveViewType.pushView),
);

final pusher = AtomicPusher.shared;
pusher.setView(view);
pusher.addListener(PusherListener(
  pusherError: (code, message) => print('$code: $message'),
  liveEnded: (reason, summary) => print(summary?.totalViewers),
));

await DeviceStore.shared.openLocalMicrophone();
await DeviceStore.shared.openLocalCamera('camera_front');

pusher.startPush(PusherInfo(
  liveID: 'live_alice',
  liveName: 'My first live',
  coverURL: 'https://example.com/cover.jpg',
));
```

Related APIs:

| API | Description |
| --- | --- |
| [`openLocalCamera`](https://pub.dev/documentation/atomic_x_core/latest/api_device_device_store/DeviceStore/openLocalCamera.html) / [`closeLocalCamera`](https://pub.dev/documentation/atomic_x_core/latest/api_device_device_store/DeviceStore/closeLocalCamera.html) | Open / close the front camera |
| [`openLocalMicrophone`](https://pub.dev/documentation/atomic_x_core/latest/api_device_device_store/DeviceStore/openLocalMicrophone.html) / [`closeLocalMicrophone`](https://pub.dev/documentation/atomic_x_core/latest/api_device_device_store/DeviceStore/closeLocalMicrophone.html) | Open / close the microphone |
| [`startPush`](https://pub.dev/documentation/atomic_x_core/latest/api_live_atomic_pusher/AtomicPusher/startPush.html) / [`stopPush`](https://pub.dev/documentation/atomic_x_core/latest/api_live_atomic_pusher/AtomicPusher/stopPush.html) | Start / end the live; the summary is delivered via `PusherListener.liveEnded` |
| [`updateConfig`](https://pub.dev/documentation/atomic_x_core/latest/api_live_atomic_pusher/AtomicPusher/updateConfig.html) | Update name, notice, visibility, cover, background, category |
| [`setMetaData`](https://pub.dev/documentation/atomic_x_core/latest/api_live_atomic_pusher/AtomicPusher/setMetaData.html) / [`deleteMetaData`](https://pub.dev/documentation/atomic_x_core/latest/api_live_atomic_pusher/AtomicPusher/deleteMetaData.html) | Write / delete live metadata |
| [`release()`](https://pub.dev/documentation/atomic_x_core/latest/api_live_atomic_pusher/AtomicPusher/release.html) | Free the pusher |

#### Live watching

The audience watches a live stream through `AtomicPlayer`:

```dart
await LiveListStore.shared.fetchLiveList(cursor: '', count: 20);
final liveID = LiveListStore.shared.liveState.liveList.value.first.liveID;

final view = AtomicLiveWidget(
  controller: AtomicLiveController.create(AtomicLiveViewType.playView),
);

final player = AtomicPlayer();
player.setView(view);

// Optional: join only when you need in-room data such as barrage, gifts, likes
// or the audience list.
// await player.joinChannel(liveID);
player.startPlay('livekit://liveid=$liveID'); // liveID: the live room ID
```

Related APIs:

Live preview (playing without `joinChannel`) requires the matching plan for `sdkAppID`; otherwise `the package you purchased does not support this ability`. See the [Live pricing page](https://trtc.io/pricing/live) and [TRTC console](https://console.trtc.io/app).

| API | Description |
| --- | --- |
| [`startPlay`](https://pub.dev/documentation/atomic_x_core/latest/api_live_atomic_player/AtomicPlayer/startPlay.html) | Play the stream; `joinChannel` is not required |
| [`joinChannel`](https://pub.dev/documentation/atomic_x_core/latest/api_live_atomic_player/AtomicPlayer/joinChannel.html) / [`leaveChannel`](https://pub.dev/documentation/atomic_x_core/latest/api_live_atomic_player/AtomicPlayer/leaveChannel.html) | Only for barrage, gifts, likes, audience list |
| [`switchStream`](https://pub.dev/documentation/atomic_x_core/latest/api_live_atomic_player/AtomicPlayer/switchStream.html) / [`getStreamList()`](https://pub.dev/documentation/atomic_x_core/latest/api_live_atomic_player/AtomicPlayer/getStreamList.html) | Change the quality / list available qualities |
| [`addListener`](https://pub.dev/documentation/atomic_x_core/latest/api_live_atomic_player/AtomicPlayer/addListener.html) | Playback errors, live ended, kicked out |

#### Switch the layout template

The layout is switched with `CoGuestStore.setLayoutTemplate` by passing a
`CoGuestLayoutTemplate` constant. After the switch, all viewers in the live room see the same
arrangement.

```dart
final coGuest = CoGuestStore.create(liveID); // liveID: the live room ID
await coGuest.setLayoutTemplate(template: CoGuestLayoutTemplate.dynamicLayout);
```

The numbers in the diagrams denote the seat indexes used by the SDK.

**`dynamicLayout` (600) — dynamic equal-sized grid, up to 9 seats.**
All participants share equal-sized cells. The grid re-flows as the seat count changes (1–9),
with the last row centered when not full.

```
1 seat        2 seats       3 seats       4 seats
┌─────────┐   ┌────┬────┐   ┌────┬────┐   ┌────┬────┐
│         │   │    │    │   │    │ 2  │   │ 1  │ 2  │
│    1    │   │ 1  │ 2  │   │ 1  ├────┤   ├────┼────┤
│ (full)  │   │    │    │   │    │ 3  │   │ 3  │ 4  │
└─────────┘   └────┴────┘   └────┴────┘   └────┴────┘

6 seats                9 seats
┌────┬────┬────┐       ┌────┬────┬────┐
│ 1  │ 2  │ 3  │       │ 1  │ 2  │ 3  │
├────┼────┼────┤       ├────┼────┼────┤
│ 4  │ 5  │ 6  │       │ 4  │ 5  │ 6  │
└────┴────┴────┘       ├────┼────┼────┤
                       │ 7  │ 8  │ 9  │
                       └────┴────┴────┘
```

**`floatLayout` (601) — full-screen host + right floating seats, 7 seats (1 host + 6 guests).**
Guest seats are small squares on top of the host video, stacked vertically along the right edge,
added dynamically from bottom to top.

```
┌───────────────────────┐
│                       │
│                  ┌───┐│
│   Host           │ 6 ││
│   (full screen)  ├───┤│
│                  │ 5 ││
│                  ├───┤│
│                  │ 4 ││
│                  ├───┤│
│                  │ 3 ││
│                  ├───┤│
│                  │ 2 ││
│                  ├───┤│
│                  │ 1 ││
│                  └───┘│
└───────────────────────┘
```

**`gridLayout` (800) — fixed 3×3 grid, 9 seats.**
All 9 slots are drawn from the start and stay unchanged; empty slots remain blank. The layout
does not re-flow with the seat count.

```
┌────┬────┬────┐
│ 1  │ 2  │ 3  │
├────┼────┼────┤
│ 4  │ 5  │ 6  │
├────┼────┼────┤
│ 7  │ 8  │ 9  │
└────┴────┴────┘
```

**`columnLayout` (801) — left large window + right column, 7 seats (1 host + 6 guests).**
The left large window (about 77% width, full height) is the main region; 6 small windows form a
single vertical column on the right, fixed and side-by-side.

```
┌──────────────┬───┐
│              │ 1 │
│              ├───┤
│              │ 2 │
│   Left       ├───┤
│              │ 3 │
│              ├───┤
│              │ 4 │
│              ├───┤
│              │ 5 │
│              ├───┤
│              │ 6 │
└──────────────┴───┘
```

#### Send barrage, likes and gifts

Both the host and the audience can use these features. The host enters the live room on calling
`startPush`, whereas the audience must call `joinChannel` first.

```dart
// Audience only: the host is already in the room after startPush.
await player.joinChannel(liveID);

final barrage = BarrageStore.create(liveID); // liveID: the live room ID
await barrage.sendTextMessage(text: 'Hello!', extensionInfo: {'color': '#FF0000'});
await barrage.sendCustomMessage(businessID: 'gift-animation', data: '{"id":1}');

await LikeStore.create(liveID).sendLike(1);

final gift = GiftStore.create(liveID);
await gift.refreshUsableGifts();
await gift.sendGift(giftID: 'gift-1', count: 1);
await gift.sendGift(giftID: 'gift-1', count: 1, receiver: 'bob'); // gift the host or a user on a seat
```

Related APIs:

| API | Description |
| --- | --- |
| [`sendTextMessage`](https://pub.dev/documentation/atomic_x_core/latest/api_barrage_barrage_store/BarrageStore/sendTextMessage.html) / [`sendCustomMessage`](https://pub.dev/documentation/atomic_x_core/latest/api_barrage_barrage_store/BarrageStore/sendCustomMessage.html) | Send text / custom barrage |
| [`sendLike`](https://pub.dev/documentation/atomic_x_core/latest/api_live_like_store/LikeStore/sendLike.html) | Send likes |
| [`sendGift`](https://pub.dev/documentation/atomic_x_core/latest/api_gift_gift_store/GiftStore/sendGift.html) | Send a gift; `receiver` targets the host or a user on a seat |
| [`refreshUsableGifts`](https://pub.dev/documentation/atomic_x_core/latest/api_gift_gift_store/GiftStore/refreshUsableGifts.html) | Refresh usable gifts |
| [`onReceiveGiftWithReceiver`](https://pub.dev/documentation/atomic_x_core/latest/api_gift_gift_store/GiftListener/onReceiveGiftWithReceiver.html) | Gift received, including the receiver |

#### Manage audience and members

```dart
final audience = LiveAudienceStore.create(liveID); // liveID: the live room ID
await audience.fetchAudienceList();
await audience.setAdministrator(userID); // userID: the target user
await audience.kickUserOutOfRoom(userID);
```

Related APIs:

| API | Description |
| --- | --- |
| [`fetchAudienceList`](https://pub.dev/documentation/atomic_x_core/latest/api_live_live_audience_store/LiveAudienceStore/fetchAudienceList.html) | Fetch the audience list |
| [`setAdministrator`](https://pub.dev/documentation/atomic_x_core/latest/api_live_live_audience_store/LiveAudienceStore/setAdministrator.html) / [`revokeAdministrator`](https://pub.dev/documentation/atomic_x_core/latest/api_live_live_audience_store/LiveAudienceStore/revokeAdministrator.html) | Set / revoke administrators |
| [`kickUserOutOfRoom`](https://pub.dev/documentation/atomic_x_core/latest/api_live_live_audience_store/LiveAudienceStore/kickUserOutOfRoom.html) / [`disableSendMessage`](https://pub.dev/documentation/atomic_x_core/latest/api_live_live_audience_store/LiveAudienceStore/disableSendMessage.html) | Remove a member / mute a user |
| [`LiveAudienceListener`](https://pub.dev/documentation/atomic_x_core/latest/api_live_live_audience_store/LiveAudienceListener-class.html) | Join and leave events |

#### Co-guest, co-host and PK

```dart
final coGuest = CoGuestStore.create(liveID); // liveID: the live room ID
await coGuest.applyForSeat(seatIndex: 0, timeout: 30);
await coGuest.disconnect();

final coHost = CoHostStore.create(liveID);
await coHost.requestHostConnection(
  targetHostLiveID: otherLiveID, // otherLiveID: the other host's live room ID
  layoutTemplate: CoHostLayoutTemplate.hostVideoLandscapeFixed2Seats,
  timeout: 30,
);

final battle = BattleStore.create(liveID);
await battle.requestBattle(
  config: BattleConfig(duration: 300, needResponse: true),
  userIDList: [otherHostUserID], // otherHostUserID: the other host's user ID
  timeout: 30,
);
```

Related APIs:

| API | Description |
| --- | --- |
| [`CoGuestStore`](https://pub.dev/documentation/atomic_x_core/latest/api_live_co_guest_store/CoGuestStore-class.html) | `applyForSeat`, `cancelApplication`, `acceptApplication` / `rejectApplication`, `inviteToSeat`, `disconnect` |
| [`CoHostStore`](https://pub.dev/documentation/atomic_x_core/latest/api_live_co_host_store/CoHostStore-class.html) | `requestHostConnection`, `cancelHostConnection`, `acceptHostConnection`, `rejectHostConnection`, `exitHostConnection` |
| [`BattleStore`](https://pub.dev/documentation/atomic_x_core/latest/api_live_battle_store/BattleStore-class.html) | `requestBattle`, `cancelBattleRequest`, `acceptBattle`, `rejectBattle`, `exitBattle` |

### Voice lounge

#### Create a voice lounge

The owner creates a lounge and opens the microphone; members join through `join(liveID)` and
leave through `leave()`, and the owner ends the lounge with `end(liveID)`.

```dart
final lounge = VoiceLounge();
lounge.addListener(LoungeListener(
  loungeError: (code, message) => print('$code: $message'),
));
lounge.create(LoungeInfo(liveName: 'Late night chat', seatCount: 8));

await DeviceStore.shared.openLocalMicrophone();

final anotherLounge = VoiceLounge();
anotherLounge.join(liveID); // liveID: the voice lounge ID
```

Related APIs:

| API | Description |
| --- | --- |
| [`create`](https://pub.dev/documentation/atomic_x_core/latest/api_live_voice_lounge/VoiceLounge/create.html) / [`join`](https://pub.dev/documentation/atomic_x_core/latest/api_live_voice_lounge/VoiceLounge/join.html) / [`leave`](https://pub.dev/documentation/atomic_x_core/latest/api_live_voice_lounge/VoiceLounge/leave.html) / [`end`](https://pub.dev/documentation/atomic_x_core/latest/api_live_voice_lounge/VoiceLounge/end.html) | Create, join, leave, end a lounge |
| [`updateLoungeInfo`](https://pub.dev/documentation/atomic_x_core/latest/api_live_voice_lounge/VoiceLounge/updateLoungeInfo.html) | Update lounge information |
| [`setMetaData`](https://pub.dev/documentation/atomic_x_core/latest/api_live_voice_lounge/VoiceLounge/setMetaData.html) / [`deleteMetaData`](https://pub.dev/documentation/atomic_x_core/latest/api_live_voice_lounge/VoiceLounge/deleteMetaData.html) | Write / delete lounge metadata |
| [`LoungeListener`](https://pub.dev/documentation/atomic_x_core/latest/api_live_voice_lounge/LoungeListener-class.html) | Error callbacks |

All `VoiceLounge` methods are synchronous `void` calls.

#### Invite to a seat and manage seats

Common voice-room interactions include inviting a listener to a seat, moving a user between
seats, and locking or muting a seat:

```dart
final coGuest = CoGuestStore.create(liveID);
await coGuest.inviteToSeat(inviteeID: 'bob', seatIndex: 2, timeout: 30); // invite a listener up
await coGuest.acceptApplication('bob'); // approve a listener's request

final seats = LiveSeatStore.create(liveID);
await seats.moveUserToSeat(userID: 'bob', targetIndex: 3); // move to another seat
await seats.kickUserOutOfSeat('bob'); // remove from the seat
await seats.lockSeat(4); // lock a seat
await seats.setSeatMode(SeatMode.apply); // free / apply-for-seat mode
```

Related APIs:

| API | Description |
| --- | --- |
| [`inviteToSeat`](https://pub.dev/documentation/atomic_x_core/latest/api_live_co_guest_store/CoGuestStore/inviteToSeat.html) / [`acceptInvitation`](https://pub.dev/documentation/atomic_x_core/latest/api_live_co_guest_store/CoGuestStore/acceptInvitation.html) | Invite a listener up / accept an invitation |
| [`applyForSeat`](https://pub.dev/documentation/atomic_x_core/latest/api_live_co_guest_store/CoGuestStore/applyForSeat.html) / [`acceptApplication`](https://pub.dev/documentation/atomic_x_core/latest/api_live_co_guest_store/CoGuestStore/acceptApplication.html) | Apply for a seat / approve an application |
| [`moveUserToSeat`](https://pub.dev/documentation/atomic_x_core/latest/api_live_live_seat_store/LiveSeatStore/moveUserToSeat.html) | Move to another seat (with `MoveSeatPolicy`) |
| [`kickUserOutOfSeat`](https://pub.dev/documentation/atomic_x_core/latest/api_live_live_seat_store/LiveSeatStore/kickUserOutOfSeat.html) | Remove a user from a seat |
| [`lockSeat`](https://pub.dev/documentation/atomic_x_core/latest/api_live_live_seat_store/LiveSeatStore/lockSeat.html) / [`unlockSeat`](https://pub.dev/documentation/atomic_x_core/latest/api_live_live_seat_store/LiveSeatStore/unlockSeat.html) | Lock / unlock a seat |
| [`muteMicrophone`](https://pub.dev/documentation/atomic_x_core/latest/api_live_live_seat_store/LiveSeatStore/muteMicrophone.html) / [`unmuteMicrophone`](https://pub.dev/documentation/atomic_x_core/latest/api_live_live_seat_store/LiveSeatStore/unmuteMicrophone.html) / [`closeRemoteMicrophone`](https://pub.dev/documentation/atomic_x_core/latest/api_live_live_seat_store/LiveSeatStore/closeRemoteMicrophone.html) | Mute / unmute / mute a remote seat |
| [`setSeatMode`](https://pub.dev/documentation/atomic_x_core/latest/api_live_live_seat_store/LiveSeatStore/setSeatMode.html) | Free or apply-for-seat mode |
| [`setFeaturedHost`](https://pub.dev/documentation/atomic_x_core/latest/api_live_live_seat_store/LiveSeatStore/setFeaturedHost.html) | Set the featured (main) host |

### Chat

#### Send and load chat messages

```dart
final input = MessageInputStore.create(conversationID: 'c2c_bob');
await input.sendMessage(payload: const TextSendMessagePayload(text: 'Hi Bob'));

final list = MessageListStore.create(conversationID: 'c2c_bob');
await list.loadMessages();
final messages = list.state.messageList.value;
```

Related APIs:

| API | Description |
| --- | --- |
| [`sendMessage`](https://pub.dev/documentation/atomic_x_core/latest/api_message_message_input_store/MessageInputStore/sendMessage.html) | Send a message; payloads are listed below |
| [`loadMessages`](https://pub.dev/documentation/atomic_x_core/latest/api_message_message_list_store/MessageListStore/loadMessages.html) / [`loadOlderMessages`](https://pub.dev/documentation/atomic_x_core/latest/api_message_message_list_store/MessageListStore/loadOlderMessages.html) | Load messages / older messages |
| [`MessageActionStore.create(message)`](https://pub.dev/documentation/atomic_x_core/latest/api_message_message_action_store/MessageActionStore/create.html) | Actions on an existing message |

Other payloads: `ImageSendMessagePayload`, `AudioSendMessagePayload`, `VideoSendMessagePayload`,
`FileSendMessagePayload`, `CustomSendMessagePayload` and `FaceSendMessagePayload`.
`SendMessageOption` adds @-mentions, quotes, read receipts and offline push.

#### Load the conversation list

```dart
final conversations = ConversationListStore.create();
await conversations.loadConversations();
await conversations.loadMoreConversations();
final list = conversations.state.conversationList.value;
```

Related APIs:

| API | Description |
| --- | --- |
| [`loadConversations`](https://pub.dev/documentation/atomic_x_core/latest/api_conversation_conversation_list_store/ConversationListStore/loadConversations.html) / [`loadMoreConversations`](https://pub.dev/documentation/atomic_x_core/latest/api_conversation_conversation_list_store/ConversationListStore/loadMoreConversations.html) | Load conversations / load the next page |
| [`markConversation`](https://pub.dev/documentation/atomic_x_core/latest/api_conversation_conversation_list_store/ConversationListStore/markConversation.html) / [`deleteConversation`](https://pub.dev/documentation/atomic_x_core/latest/api_conversation_conversation_list_store/ConversationListStore/deleteConversation.html) | Mark a conversation as read / delete a conversation |
| [`pinConversation`](https://pub.dev/documentation/atomic_x_core/latest/api_conversation_conversation_list_store/ConversationListStore/pinConversation.html) / [`setConversationDraft`](https://pub.dev/documentation/atomic_x_core/latest/api_conversation_conversation_list_store/ConversationListStore/setConversationDraft.html) | Pin / set a draft |
| [`clearConversationUnreadCount`](https://pub.dev/documentation/atomic_x_core/latest/api_conversation_conversation_list_store/ConversationListStore/clearConversationUnreadCount.html) | Clear the unread count |

#### Manage contacts and groups

```dart
await ContactStore.shared.loadFriends();
await ContactStore.shared.addFriend(userID: 'bob', addWording: 'Hi');

await GroupStore.shared.createGroup(
  params: GroupCreateParams(groupName: 'Team', memberList: ['bob']),
);
await GroupStore.shared.joinGroup(groupID: 'group_1');

final members = GroupMemberStore.create(groupID: 'group_1');
await members.loadMembers(roleList: []);
```

Related APIs:

| API | Description |
| --- | --- |

#### Search users, groups and messages

```dart
final search = SearchStore.create();
await search.search(keywordList: ['alice']);
final users = search.state.userList.value;
```

Related APIs:

| API | Description |
| --- | --- |
| [`searchMore`](https://pub.dev/documentation/atomic_x_core/latest/api_search_search_store/SearchStore/searchMore.html) | Load the next page |

### Conference

#### Create and join a conference

```dart
await DeviceStore.shared.openLocalMicrophone();
await DeviceStore.shared.openLocalCamera('camera_front');

await RoomStore.shared.createAndJoinRoom(
  roomID: 'room_1', // roomID: the conference ID
  roomType: RoomType.standard,
  options: CreateRoomOptions(roomName: 'Weekly sync'),
);

final participants = RoomParticipantStore.create('room_1');
await participants.getParticipantList(null);
await participants.setAdmin(userID); // userID: the target user
```

Related APIs:

| API | Description |
| --- | --- |
| [`createAndJoinRoom`](https://pub.dev/documentation/atomic_x_core/latest/api_room_room_store/RoomStore/createAndJoinRoom.html) / [`joinRoom`](https://pub.dev/documentation/atomic_x_core/latest/api_room_room_store/RoomStore/joinRoom.html) | Create and join / join a conference |
| [`leaveRoom`](https://pub.dev/documentation/atomic_x_core/latest/api_room_room_store/RoomStore/leaveRoom.html) / [`endRoom`](https://pub.dev/documentation/atomic_x_core/latest/api_room_room_store/RoomStore/endRoom.html) | Leave / end the conference |
| [`RoomParticipantStore.create(roomID)`](https://pub.dev/documentation/atomic_x_core/latest/api_room_room_participant_store/RoomParticipantStore/create.html) | Create a participant store instance |
| [`RoomListener`](https://pub.dev/documentation/atomic_x_core/latest/api_room_room_store/RoomListener-class.html) / [`RoomParticipantListener`](https://pub.dev/documentation/atomic_x_core/latest/api_room_room_participant_store/RoomParticipantListener-class.html) | Conference and participant events |

Typical participant-management methods include `getParticipantList`,
`promoteAudienceToParticipant`, `setAdmin`, `kickUser` and `disableAllMessages`.

#### Render a participant

```dart
final participants = RoomParticipantStore.create('room_1');
await participants.getParticipantList(null);
final participant = participants.state.participantList.value.first;

final controller = RoomParticipantController.create(
  streamType: VideoStreamType.camera,
  participant: participant,
);
```

Related APIs:

| API | Description |
| --- | --- |
| [`RoomParticipantWidget(controller: ...)`](https://pub.dev/documentation/atomic_x_core/latest/api_view_room_room_participant_widget/RoomParticipantWidget-class.html) | Add the widget to the widget tree to render the member |
| [`updateStreamType`](https://pub.dev/documentation/atomic_x_core/latest/api_view_room_room_participant_widget/RoomParticipantController/updateStreamType.html) | Switch camera / screen sharing |
| [`updateParticipant`](https://pub.dev/documentation/atomic_x_core/latest/api_view_room_room_participant_widget/RoomParticipantController/updateParticipant.html) | Switch members |

#### Schedule a conference

```dart
await RoomStore.shared.scheduleRoom(
  roomID: 'room_2', // roomID: the conference ID
  options: ScheduleRoomOptions(
    roomName: 'Weekly sync',
    scheduleStartTime: startTime, // startTime: start timestamp in seconds
    scheduleEndTime: endTime, // endTime: end timestamp in seconds
    scheduleAttendees: ['bob'],
  ),
);
```

Related APIs:

| API | Description |
| --- | --- |
| [`getScheduledRoomList`](https://pub.dev/documentation/atomic_x_core/latest/api_room_room_store/RoomStore/getScheduledRoomList.html) | Fetch scheduled conferences |
| [`updateScheduledRoom`](https://pub.dev/documentation/atomic_x_core/latest/api_room_room_store/RoomStore/updateScheduledRoom.html) / [`cancelScheduledRoom`](https://pub.dev/documentation/atomic_x_core/latest/api_room_room_store/RoomStore/cancelScheduledRoom.html) | Update / cancel a schedule |
| [`addScheduledAttendees`](https://pub.dev/documentation/atomic_x_core/latest/api_room_room_store/RoomStore/addScheduledAttendees.html) / [`removeScheduledAttendees`](https://pub.dev/documentation/atomic_x_core/latest/api_room_room_store/RoomStore/removeScheduledAttendees.html) | Add / remove attendees |

### Common capabilities

#### Apply beauty effects

```dart
final beauty = BaseBeautyStore.shared;
beauty.setSmoothLevel(0.5);
beauty.setWhitenessLevel(0.5);
beauty.setRuddyLevel(0.3);
```

Related APIs:

| API | Description |
| --- | --- |
| [`setSmoothLevel`](https://pub.dev/documentation/atomic_x_core/latest/api_device_base_beauty_store/BaseBeautyStore/setSmoothLevel.html) / [`setWhitenessLevel`](https://pub.dev/documentation/atomic_x_core/latest/api_device_base_beauty_store/BaseBeautyStore/setWhitenessLevel.html) / [`setRuddyLevel`](https://pub.dev/documentation/atomic_x_core/latest/api_device_base_beauty_store/BaseBeautyStore/setRuddyLevel.html) | Smooth, whiten and ruddy levels |
| [`reset()`](https://pub.dev/documentation/atomic_x_core/latest/api_device_base_beauty_store/BaseBeautyStore/reset.html) | Restore defaults |

#### Set audio effects

```dart
final effect = AudioEffectStore.shared;
effect.setAudioChangerType(AudioChangerType.child);
effect.setAudioReverbType(AudioReverbType.ktv);
effect.setVoiceEarMonitorEnable(true);
effect.setVoiceEarMonitorVolume(60);
```

Related APIs:

| API | Description |
| --- | --- |
| [`setAudioChangerType`](https://pub.dev/documentation/atomic_x_core/latest/api_device_audio_effect_store/AudioEffectStore/setAudioChangerType.html) / [`setAudioReverbType`](https://pub.dev/documentation/atomic_x_core/latest/api_device_audio_effect_store/AudioEffectStore/setAudioReverbType.html) | Voice changer and reverb |
| [`setVoiceEarMonitorEnable`](https://pub.dev/documentation/atomic_x_core/latest/api_device_audio_effect_store/AudioEffectStore/setVoiceEarMonitorEnable.html) / [`setVoiceEarMonitorVolume`](https://pub.dev/documentation/atomic_x_core/latest/api_device_audio_effect_store/AudioEffectStore/setVoiceEarMonitorVolume.html) | Ear monitor on/off and volume |
| [`reset()`](https://pub.dev/documentation/atomic_x_core/latest/api_device_audio_effect_store/AudioEffectStore/reset.html) | Restore defaults |

#### Screen sharing

```dart
final screen = ScreenShareStore.shared;
screen.startScreenShare();
screen.stopScreenShare();
```

Related APIs:

| API | Description |
| --- | --- |
| [`startScreenShare`](https://pub.dev/documentation/atomic_x_core/latest/api_device_screen_share_store/ScreenShareStore/startScreenShare.html) | Start sharing; pass `iOSAppGroup` on iOS, `sourceId` on desktop |
| [`getShareSources()`](https://pub.dev/documentation/atomic_x_core/latest/api_device_screen_share_store/ScreenShareStore/getShareSources.html) | Desktop: enumerate screens / windows |
| [`stopScreenShare`](https://pub.dev/documentation/atomic_x_core/latest/api_device_screen_share_store/ScreenShareStore/stopScreenShare.html) | Stop sharing |

#### Play background music

```dart
final music = MusicStore.create(liveID: liveID); // liveID: the live room ID
await music.startPlay(AudioMusicParam(path: musicURL)); // musicURL: the music file path or URL
music.setMusicVolume(60);
music.pausePlay();
music.resumePlay();
music.stopPlay();
```

Related APIs:

| API | Description |
| --- | --- |
| [`startPlay`](https://pub.dev/documentation/atomic_x_core/latest/api_device_music_store/MusicStore/startPlay.html) / [`stopPlay`](https://pub.dev/documentation/atomic_x_core/latest/api_device_music_store/MusicStore/stopPlay.html) | Start / stop playback |
| [`pausePlay`](https://pub.dev/documentation/atomic_x_core/latest/api_device_music_store/MusicStore/pausePlay.html) / [`resumePlay`](https://pub.dev/documentation/atomic_x_core/latest/api_device_music_store/MusicStore/resumePlay.html) | Pause / resume playback |
| [`setMusicVolume`](https://pub.dev/documentation/atomic_x_core/latest/api_device_music_store/MusicStore/setMusicVolume.html) | Set the volume |
| [`seek`](https://pub.dev/documentation/atomic_x_core/latest/api_device_music_store/MusicStore/seek.html) / [`setPitch`](https://pub.dev/documentation/atomic_x_core/latest/api_device_music_store/MusicStore/setPitch.html) | Jump to a position / change pitch |
| [`MusicListener`](https://pub.dev/documentation/atomic_x_core/latest/api_device_music_store/MusicListener-class.html) | Completion and errors |

#### Adjust volume and switch devices

```dart
final devices = DeviceStore.shared;
devices.setMicrophoneVolume(80);
devices.setSpeakerVolume(60);
devices.setCurrentSpeaker(devices.state.speakerList.value.first);
devices.setCurrentCamera(devices.state.cameraList.value.first);
```

Related APIs:

| API | Description |
| --- | --- |
| [`setMicrophoneVolume`](https://pub.dev/documentation/atomic_x_core/latest/api_device_device_store/DeviceStore/setMicrophoneVolume.html) / [`setSpeakerVolume`](https://pub.dev/documentation/atomic_x_core/latest/api_device_device_store/DeviceStore/setSpeakerVolume.html) | Microphone / speaker volume |
| [`setCurrentSpeaker`](https://pub.dev/documentation/atomic_x_core/latest/api_device_device_store/DeviceStore/setCurrentSpeaker.html) / [`setCurrentCamera`](https://pub.dev/documentation/atomic_x_core/latest/api_device_device_store/DeviceStore/setCurrentCamera.html) | Switch speaker / camera |
| [`switchCamera`](https://pub.dev/documentation/atomic_x_core/latest/api_device_device_store/DeviceStore/switchCamera.html) | Switch between the front and back cameras |
| [`updateVideoQuality`](https://pub.dev/documentation/atomic_x_core/latest/api_device_device_store/DeviceStore/updateVideoQuality.html) | Adjust video quality |

## Handling errors

Most APIs report failures through the operation result:

```dart
final result = await AtomicPlayer().joinChannel(liveID); // liveID: the live room ID
if (!result.isSuccess) {
  print('code=${result.errorCode}, message=${result.errorMessage}');
}
```

Error handling:

| Case | How errors arrive |
| --- | --- |
| `void` APIs (`startPlay`, `startPush`, `VoiceLounge`) | `PlayerListener`, `PusherListener`, `LoungeListener` |
| Device errors | `DeviceState.microphoneLastError` / `cameraLastError` |
| Experimental APIs | `callExperimentalAPI`, `subscribeExperimentalEvent` / `unsubscribeExperimentalEvent` |

## Desktop media mixing

Desktop-only media mixing (local transcoding, multi-source layout editing, preview
canvas and scene management) lives in the separate
[`atomic_x_core_media_mixing`](https://pub.dev/packages/atomic_x_core_media_mixing) plugin for
macOS and Windows. It is optional and depends on `atomic_x_core`; this package does
not depend on it.

## Resources

- [Package on pub.dev](https://pub.dev/packages/atomic_x_core) — [changelog](https://pub.dev/packages/atomic_x_core/changelog), [versions](https://pub.dev/packages/atomic_x_core/versions).
- [Dart API reference](https://pub.dev/documentation/atomic_x_core/latest/) — every Store, state, enum and widget.
- [TRTC console](https://console.trtc.io/app) for `sdkAppID`, [Secure authentication with userSig](https://trtc.io/document/35166), [IM console](https://console.trtc.io/chat) for push certificates.
- [trtc.io](https://trtc.io/document) for product documentation.

## License

Apache License 2.0. See [LICENSE](LICENSE).

## Recommended resources

To use a complete, ready-to-use UI instead of building the interface yourself, use the
matching UIKit components:

- Live streaming: [`tencent_live_uikit`](https://pub.dev/packages/tencent_live_uikit)
- Conference: [`tencent_conference_uikit`](https://pub.dev/packages/tencent_conference_uikit)
- Call: [`tencent_calls_uikit`](https://pub.dev/packages/tencent_calls_uikit)

## Contact us

For any inquiries or feedback, please contact [info_rtc@tencent.com](mailto:info_rtc@tencent.com).
