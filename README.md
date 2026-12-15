# atomic_x_core

English | [简体中文](https://github.com/Tencent-RTC/AtomicXCore_Flutter/blob/main/README-ZH.md)

Add live streaming, voice rooms, conferences, calls and chat to a Flutter app without building the
signaling and media infrastructure yourself. `atomic_x_core` provides the common features these
scenarios need, ready to use: start a live stream, watch one, connect with guests, send gifts,
manage participants, run a voice room with seats, hold a conference, or make an audio/video call.

- **Live** — live list, push and playback, co-guest, cross-room connection, PK battles, barrage, likes, gifts and statistics.
- **Voice lounge** — voice rooms, seats, invitations, seat management and background music.
- **Conference** — create and join a conference, participant management, member video, scheduled conferences.
- **Chat** — conversations, messages (text, image, audio, video, file, quotes), contacts, groups and search.
- **Call** — audio/video calls, call history and offline push customization.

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

Some capabilities are app-wide and always the same object: signing in, devices, beauty, audio
effects and the live list. Others belong to one live stream, voice room or conference, so they are
created with that session's ID — barrage for one live stream, participants for one conference, and
so on. Asking for the same ID twice gives you the same object, which keeps the state of each
session separate.

```dart
final devices = DeviceStore.shared;              // app-wide
final barrage = BarrageStore.create(liveID);     // belongs to this live stream
final participants = RoomParticipantStore.create(conferenceID); // belongs to this conference
```

Playback (`AtomicPlayer()`), `VoiceLounge()` and chat helpers create a new object each time;
live and conference helpers are kept per ID until the session ends.

### Operation feedback

Every operation that talks to the service returns a result. Check `isSuccess` first; on failure,
`errorCode` and `errorMessage` tell you what went wrong. Some results also carry the data you
asked for, such as `liveInfo` for live details or `data` and `cursor` for a paged list.

```dart
final result = await LiveListStore.shared.fetchLiveList(cursor: '', count: 20);
if (!result.isSuccess) {
  print('code=${result.errorCode}, message=${result.errorMessage}');
}
```

There is no `onError` callback parameter on these methods. See [Handling errors](#handling-errors)
for the few calls that report errors through listeners instead.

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

One-shot events use a listener object, registered with `addListener` / `removeListener` on
`AtomicPlayer`, `AtomicPusher`, `VoiceLounge` and `CallStore`, or with an
`addXxxListener` / `removeXxxListener` pair on the other stores.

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

See [Secure authentication with userSig](https://trtc.io/document/35166) for the algorithm.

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

The host opens the microphone and camera, binds a preview view with `setView`, then calls
`startPush`. Create the view after login so the preview is bound to the signed-in user.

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
| `openLocalCamera` | Open the front camera; close with `closeLocalMicrophone` / `closeLocalCamera` |
| `startPush` / `stopPush` | Start / end the live; summary in `PusherListener.liveEnded` |
| `updateConfig` | Update name, notice, visibility, cover, background, category |
| `setMetaData` / `deleteMetaData` | Write / delete live metadata |
| `pusher.state` | `networkState`, `statistics`, `pusherInfo`, `totalViewerCount` |
| `release()` | Free the pusher |

#### Live watching

The audience watches the live stream with `AtomicPlayer`:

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
| `startPlay` | Play the stream; `joinChannel` is not required |
| `joinChannel` / `leaveChannel` | Only for barrage, gifts, likes, audience list |
| `switchStream` / `getStreamList()` | Change / list playback qualities |
| `addListener` | Playback errors, live ended, kicked out |
| `player.state` | `playbackStatus`, `statistics`, `totalViewerCount`, `metaData` |

#### Switch the layout template

Change the layout with `CoGuestStore.setLayoutTemplate` by passing one of the
`CoGuestLayoutTemplate` constants. The new arrangement applies to every viewer.

```dart
final coGuest = CoGuestStore.create(liveID); // liveID: the live room ID
await coGuest.setLayoutTemplate(template: CoGuestLayoutTemplate.dynamicLayout);
```

The numbers in the diagrams are the seat indexes used by the SDK.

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

Both the host and the audience can use these features. The host enters the live room through
`startPush`; the audience needs `joinChannel` first.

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
| `sendTextMessage` / `sendCustomMessage` | Send text / custom barrage |
| `sendLike` | Send likes |
| `sendGift` | Send a gift; `receiver` targets the host or a user on a seat |
| `refreshUsableGifts` | Refresh usable gifts |
| `barrageState.messageList` | Barrage messages |
| `giftState.usableGifts` | Usable gift categories and lists |
| `onReceiveGiftWithReceiver` | Gift received, including the receiver |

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
| `fetchAudienceList` | Fetch the audience list |
| `setAdministrator` / `revokeAdministrator` | Set / revoke administrators |
| `kickUserOutOfRoom` / `disableSendMessage` | Kick / mute a user |
| `liveAudienceState` | `audienceList`, `audienceCount`, `adminList`, `messageBannedUserList` |
| `LiveAudienceListener` | Join and leave events |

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
| `CoGuestStore` | `applyForSeat`, `cancelApplication`, `acceptApplication` / `rejectApplication`, `inviteToSeat`, `disconnect` |
| `CoHostStore` | `requestHostConnection`, `cancelHostConnection`, `acceptHostConnection`, `rejectHostConnection`, `exitHostConnection` |
| `BattleStore` | `requestBattle`, `cancelBattleRequest`, `acceptBattle`, `rejectBattle`, `exitBattle` |

### Voice lounge

#### Create a voice lounge

The owner creates a lounge and opens the microphone; members join with `join(liveID)` and leave
with `leave()`, and the owner ends it with `end(liveID)`.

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
| `create` / `join` / `leave` / `end` | Create, join, leave, end a lounge |
| `updateLoungeInfo` | Update lounge information |
| `setMetaData` / `deleteMetaData` | Write / delete lounge metadata |
| `lounge.state` | Lounge state |
| `LoungeListener` | Error callbacks |

All `VoiceLounge` methods are synchronous `void` calls.

#### Invite to a seat and manage seats

Common voice-room interactions are invite to a seat, move a user between seats, and lock or
mute a seat:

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
| `inviteToSeat` / `acceptInvitation` | Invite a listener up / accept an invitation |
| `applyForSeat` / `acceptApplication` | Apply for a seat / approve an application |
| `moveUserToSeat` | Move to another seat (with `MoveSeatPolicy`) |
| `kickUserOutOfSeat` | Remove a user from a seat |
| `lockSeat` / `unlockSeat` | Lock / unlock a seat |
| `muteMicrophone` / `unmuteMicrophone` / `closeRemoteMicrophone` | Mute / unmute / mute a remote seat |
| `setSeatMode` | Free or apply-for-seat mode |
| `setFeaturedHost` | Set the featured (main) host |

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
| `sendMessage` | Send a message; payloads listed below |
| `loadMessages` / `loadOlderMessages` | Load messages / older messages |
| `state.hasOlderMessages` | Whether older messages exist |
| `MessageActionStore.create(message)` | Actions on an existing message |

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
| `loadConversations` / `loadMoreConversations` | Load / load more conversations |
| `state.hasMoreConversations` | Whether more conversations exist |
| `state.totalUnreadCount` | Total unread count |
| `markConversation` / `deleteConversation` | Mark as read / delete |
| `pinConversation` / `setConversationDraft` | Pin / set a draft |
| `clearConversationUnreadCount` | Clear the unread count |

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
| `ContactStore.shared.state` | `friendList`, `friendApplicationList`, `blackList` |
| `GroupStore.shared.state` | `joinedGroupList`, `applicationList` |
| `GroupMemberStore.state.memberList` | Group members |
| `GroupStore.shared.groupEventStream` | Group events |

#### Search users, groups and messages

```dart
final search = SearchStore.create();
await search.search(keywordList: ['alice']);
final users = search.state.userList.value;
```

Related APIs:

| API | Description |
| --- | --- |
| `SearchStore.state` | `userList`, `friendList`, `groupList`, `groupMemberList`, `messageResults` |
| `searchMore` | Load the next page |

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
| `createAndJoinRoom` / `joinRoom` | Create and join / join a conference |
| `leaveRoom` / `endRoom` | Leave / end the conference |
| `RoomParticipantStore.create(roomID)` | Create the participant store |
| `participants.state` | `participantList`, `audienceList`, `localParticipant` |
| `RoomListener` / `RoomParticipantListener` | Conference and participant events |

Participant methods: `getParticipantList`, `promoteAudienceToParticipant`, `setAdmin`, `kickUser`,
`disableAllMessages`.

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
| `RoomParticipantWidget(controller: ...)` | Put it in the widget tree to render the member |
| `updateStreamType` | Switch camera / screen sharing |
| `updateParticipant` | Switch members |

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
| `state.scheduledRoomList` | Scheduled conferences |
| `getScheduledRoomList` | Fetch scheduled conferences |
| `updateScheduledRoom` / `cancelScheduledRoom` | Update / cancel a schedule |
| `addScheduledAttendees` / `removeScheduledAttendees` | Add / remove attendees |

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
| `setSmoothLevel` / `setWhitenessLevel` / `setRuddyLevel` | Smooth / whiten / ruddy levels |
| `baseBeautyState` | Current levels |
| `reset()` | Restore defaults |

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
| `setAudioChangerType` / `setAudioReverbType` | Voice changer / reverb |
| `setVoiceEarMonitorEnable` / `setVoiceEarMonitorVolume` | Ear monitor on/off and volume |
| `audioEffectState` | Current settings |
| `reset()` | Restore defaults |

#### Screen sharing

```dart
final screen = ScreenShareStore.shared;
screen.startScreenShare();
screen.stopScreenShare();
```

Related APIs:

| API | Description |
| --- | --- |
| `startScreenShare` | Start sharing; pass `iOSAppGroup` on iOS, `sourceId` on desktop |
| `getShareSources()` | Desktop: enumerate screens / windows |
| `stopScreenShare` | Stop sharing |
| `state.screenStatus` | Sharing status |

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
| `startPlay` / `stopPlay` | Start / stop playback |
| `pausePlay` / `resumePlay` | Pause / resume playback |
| `setMusicVolume` | Set the volume |
| `seek` / `setPitch` | Jump to a position / change pitch |
| `musicState` | `playStatus`, `playProgress`, `totalDuration`, `musicVolume` |
| `MusicListener` | Completion and errors |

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
| `setMicrophoneVolume` / `setSpeakerVolume` | Microphone / speaker volume |
| `setCurrentSpeaker` / `setCurrentCamera` | Switch speaker / camera |
| `switchCamera` | Toggle front / back camera |
| `updateVideoQuality` | Adjust video quality |
| `state.microphoneVolume` / `state.speakerVolume` | Current volumes |
| `state.currentMicrophone` / `state.currentSpeaker` / `state.currentCamera` | Current devices |
| `state.microphoneList` / `state.speakerList` / `state.cameraList` | Device lists (microphone list is desktop-only) |

## Handling errors

Most APIs report failure through the returned result:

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

For a complete, ready-to-use UI instead of building the interface yourself, use the matching
UIKit components:

- Live streaming: [`tencent_live_uikit`](https://pub.dev/packages/tencent_live_uikit)
- Conference: [`tencent_conference_uikit`](https://pub.dev/packages/tencent_conference_uikit)
- Call: [`tencent_calls_uikit`](https://pub.dev/packages/tencent_calls_uikit)

## Contact us

For any inquiries or feedback, please contact [info_rtc@tencent.com](mailto:info_rtc@tencent.com).
