# atomic_x_core

[English](https://pub.dev/packages/atomic_x_core) | 简体中文

在 Flutter 应用里快速做出直播、语聊房、会议、通话和聊天，不需要自己搭建信令与音视频服务。
`atomic_x_core` 把这些场景常用的功能直接准备好：主播开播、观众观看、观众连麦、送礼互动、
成员管理、语聊房麦位玩法、多人会议、音视频通话，拿来就能用。

- **直播** — 直播列表、推流与观看、观众连麦、主播跨房连麦、PK 对战、弹幕、点赞、礼物、直播统计。
- **语聊房** — 多人语音互动、麦位、邀请上麦、麦位管理、背景音乐。
- **会议** — 创建与加入会议、成员管理、成员画面、预定会议。
- **聊天** — 会话、消息（文本、图片、语音、视频、文件、引用）、联系人、群组、搜索。
- **通话** — 音频/视频通话、通话记录、离线推送自定义。

摄像头、麦克风、美颜、音效与屏幕共享在各个场景中的用法一致。

## 目录

- [快速开始](#快速开始)
  - [环境要求](#环境要求)
  - [安装](#安装)
  - [获取 SDKAppID](#获取-sdkappid)
  - [最简单的用法](#最简单的用法)
- [核心概念](#核心概念)
  - [全局能力与场景能力](#全局能力与场景能力)
  - [操作反馈](#操作反馈)
  - [状态与事件](#状态与事件)
- [示例](#示例)
  - [准备工作](#准备工作)
    - [登录并监听登录态事件](#登录并监听登录态事件)
  - [直播](#直播)
    - [直播推流](#直播推流)
    - [直播观看](#直播观看)
    - [切换布局模板](#切换布局模板)
    - [发送弹幕、点赞与礼物](#发送弹幕点赞与礼物)
    - [管理观众与成员](#管理观众与成员)
    - [连麦与 PK](#连麦与-pk)
  - [语聊房](#语聊房)
    - [创建语聊房](#创建语聊房)
    - [邀请上麦与麦位管理](#邀请上麦与麦位管理)
  - [聊天](#聊天)
    - [发送并加载聊天消息](#发送并加载聊天消息)
    - [加载会话列表](#加载会话列表)
    - [管理联系人与群组](#管理联系人与群组)
    - [搜索用户、群组与消息](#搜索用户群组与消息)
  - [会议](#会议)
    - [创建并加入会议](#创建并加入会议)
    - [渲染参会成员画面](#渲染参会成员画面)
    - [预定会议](#预定会议)
  - [通用能力](#通用能力)
    - [调节音量与切换设备](#调节音量与切换设备)
    - [开启美颜](#开启美颜)
    - [设置音效](#设置音效)
    - [播放背景音乐](#播放背景音乐)
- [错误处理](#错误处理)
- [桌面端媒体混流](#桌面端媒体混流)
- [相关资源](#相关资源)
- [许可证](#许可证)
- [推荐资源](#推荐资源)
- [联系我们](#联系我们)

## 快速开始

### 环境要求

- Dart SDK `>=3.4.3 <4.0.0`，Flutter `>=3.3.0`。
- Android `minSdk 21`（`compileSdk 34`）、iOS 12.0+、macOS 11.0+、Windows 与 OHOS；暂不支持 Web 与 Linux。

### 安装

```sh
flutter pub add atomic_x_core
```

或者在 `pubspec.yaml` 中手动添加（建议使用 [pub.dev](https://pub.dev/packages/atomic_x_core) 上的最新版本）：

```yaml
dependencies:
  atomic_x_core: ^5.4.0+1  # or the latest version on pub.dev
```

### 获取 SDKAppID

在 [TRTC 控制台](https://console.cloud.tencent.com/trtc/app) 创建应用，即可获得 `sdkAppID`。
每位用户还需要你自己账号体系中的 `userID`，以及由服务端签发的 `userSig`；签发方式见
[UserSig 安全鉴权](https://cloud.tencent.com/document/product/647/17275)。
不要把签发 `userSig` 用的密钥放进客户端。

### 最简单的用法

```dart
import 'package:atomic_x_core/atomicxcore.dart';

Future<void> start() async {
  final result = await LoginStore.shared.login(
    sdkAppID: 1400000000,
    userID: 'alice',
    userSig: '<userSig>', // 由你的服务端生成
  );
  if (!result.isSuccess) return;

  AtomicPusher.shared.startPush(PusherInfo(liveID: 'live_alice', liveName: 'My first live'));
}
```

## 核心概念

### 全局能力与场景能力

有些能力整个 App 共用一份，比如登录、设备、美颜、音效和直播列表；另一些能力只属于某一场
直播、语聊房或会议，需要带上那一场的 ID 获取，比如某场直播的弹幕、某场会议的成员列表。
同一个 ID 多次获取拿到的是同一个对象，各场次的状态彼此独立，不会串场。

```dart
final devices = DeviceStore.shared;                       // 整个 App 共用
final barrage = BarrageStore.create(liveID);              // 只属于这场直播
final participants = RoomParticipantStore.create(conferenceID); // 只属于这场会议
```

播放（`AtomicPlayer()`）、`VoiceLounge()` 与聊天相关对象每次都会新建；直播与会议相关对象按 ID
保留到该场次结束。

### 操作反馈

发起一个操作后会返回一个结果：先用 `isSuccess` 判断是否成功，失败时用 `errorCode` 和
`errorMessage` 定位原因。有些结果还会带上你要的数据，例如直播详情的 `liveInfo`、
分页列表的 `data` 与 `cursor`。

```dart
final result = await LiveListStore.shared.fetchLiveList(cursor: '', count: 20);
if (!result.isSuccess) {
  print('code=${result.errorCode}, message=${result.errorMessage}');
}
```

这些方法没有 `onError` 回调参数。少数通过监听器报告错误的调用见[错误处理](#错误处理)。

### 状态与事件

状态以 `ValueListenable` 字段的形式挂在 `state`（或 `giftState`、`barrageState` 等 getter）上，
可直接配合 `ValueListenableBuilder` 使用：

```dart
final player = AtomicPlayer();

ValueListenableBuilder<int>(
  valueListenable: player.state.totalViewerCount,
  builder: (context, count, child) => Text('$count viewers'),
);
```

也可以用普通监听器观察状态，记得在 widget 销毁时用 `removeListener` 移除。

一次性业务事件使用监听器对象，下面的片段沿用上面的 `player` 实例。`AtomicPlayer`、`AtomicPusher`、
`VoiceLounge`、`CallStore` 用 `addListener` / `removeListener` 注册，其余 Store 用
`addXxxListener` / `removeXxxListener`（例如 `addLiveAudienceListener`）：

```dart
final listener = PlayerListener(
  seiReceived: (data) => print('SEI: ${data.length} bytes'),
  playerError: (code, message) => print('播放错误 $code: $message'),
  liveEnded: (reason) => print('直播结束: $reason'),
  kickedOut: (reason, message) => print('被踢出: $message'),
);
player.addListener(listener);
// 不再需要时移除。
player.removeListener(listener);
```

少数领域直接暴露 `Stream`，例如 `loginEventStream`、`groupEventStream`、`messageEventStream`。

## 示例

以下片段默认已导入本包：

```dart
import 'package:atomic_x_core/atomicxcore.dart';
```

### 准备工作

#### 登录并监听登录态事件

请先监听 `loginEventStream` 再调用 `login`，避免漏掉事件；不再需要时用
`subscription.cancel()` 取消订阅：

```dart
final subscription = LoginStore.shared.loginEventStream.listen((event) {
  switch (event) {
    case LoginEvent.kickedOffline:
      navigateToLoginPage(); // 你的登录页跳转
      break;
    case LoginEvent.loginExpired:
      refreshUserSigAndLogin(); // 你的 userSig 刷新逻辑
      break;
  }
});

final result = await LoginStore.shared.login(
  sdkAppID: 1400000000,
  userID: 'alice',
  userSig: '<userSig>', // 由你的服务端生成
);
```

`setSelfInfo` 与 `setCertificateID` 是可选的：`setCertificateID(Map<String, String>)`
用于配置各厂商的离线推送证书，可以在登录前调用（证书 ID 从
[IM 控制台](https://console.cloud.tencent.com/im) 获取）。

### 直播

#### 直播推流

主播打开麦克风与摄像头，用 `setView` 绑定预览视图，再调用 `startPush`。
视图建议在登录成功后创建，这样预览会绑定到已登录的用户。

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
pusher.setMetaData({'topic': 'music'});
```

- `camera_front` 表示前置摄像头；关闭使用 `closeLocalMicrophone` 与 `closeLocalCamera`。
- `startPush` / `stopPush` 创建与结束直播间，直播统计（`PusherSummary`）在 `PusherListener.liveEnded` 中回调。
- `setMetaData` / `deleteMetaData` 写入与删除直播间元数据。
- `updateConfig` 用于更新直播名称、公告、可见性、封面、背景与分类。
- 推流状态见 `pusher.state`：`networkState`、`statistics`、`pusherInfo`、`totalViewerCount`。
- 不再使用时调用 `release()` 释放推流器。

#### 直播观看

观众用 `AtomicPlayer` 观看直播并拉流播放：

```dart
await LiveListStore.shared.fetchLiveList(cursor: '', count: 20);
final liveID = LiveListStore.shared.liveState.liveList.value.first.liveID;

final view = AtomicLiveWidget(
  controller: AtomicLiveController.create(AtomicLiveViewType.playView),
);

final player = AtomicPlayer();
player.setView(view);
player.addListener(PlayerListener(
  playerError: (code, message) => print('$code: $message'),
  liveEnded: (reason) => print('Live ended: $reason'),
  kickedOut: (reason, message) => print('Kicked out: $message'),
));

// 可选：需要弹幕、礼物、点赞、观众列表等房内数据时才调用。
// await player.joinChannel(liveID);
player.startPlay('livekit://liveid=$liveID'); // liveID：直播间 ID
```

- `startPlay` 开始播放该直播间的流，播放**不需要**调用 `joinChannel`。
- 只有在需要房内数据（弹幕、礼物、点赞、观众列表等按直播间 ID 组织的能力）时才调用 `joinChannel`，离开时用 `leaveChannel`。
- **直播预览**（不调用 `joinChannel` 直接 `startPlay`）要求 `sdkAppID` 开通对应套餐；未开通时播放会返回
  `the package you purchased does not support this ability`。套餐说明见
  [TRTC 套餐包文档](https://cloud.tencent.com/document/product/647/105439)，可在
  [TRTC 控制台](https://console.cloud.tencent.com/trtc/app) 开通。
- `player.state.metaData` 是主播写入的直播间元数据。
- `switchStream` 可切换清晰度，`getStreamList()` 返回可用清晰度。
- 播放状态见 `player.state`：`playbackStatus`、`statistics`、`totalViewerCount`、`metaData`。
- `liveState`（`liveList`、`liveListCursor`、`currentLive`）是响应式的；`LiveListStore.shared.reset()` 会清空缓存的列表状态。

#### 切换布局模板

更改布局使用通用的 `LiveListStore.shared.updateLiveInfo` 接口：设置 `LiveInfo.seatTemplate`，
并传入 `ModifyFlag.seatTemplate`。更改后作用于整个直播间，所有观众看到的排布一致。

```dart
await LiveListStore.shared.updateLiveInfo(
  liveInfo: LiveInfo(liveID: liveID, seatTemplate: const VideoDynamicGrid9Seats()),
  modifyFlagList: [ModifyFlag.seatTemplate],
);
```

对外提供四种布局，模板 ID 与 `CoGuestLayoutTemplate` 中的常量一致
（`dynamicLayout` 600、`floatLayout` 601、`gridLayout` 800、`columnLayout` 801）。
下图中的数字即 SDK 使用的麦位序号。

**`dynamicLayout`（600）/ `VideoDynamicGrid9Seats` — 竖屏动态等分宫格，最多 9 个麦位。**
所有参与者共享等大格子；宫格随麦位数（1～9）自动重新排布，最后一行不满时居中显示。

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

**`floatLayout`（601）/ `VideoDynamicFloat7Seats` — 主播全屏 + 右侧悬浮麦位，7 个麦位（1 主播 + 6 观众）。**
观众麦位为叠在主播画面上的小方块，沿右边缘垂直堆叠，按从下到上的顺序动态加入。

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
Main: full screen  VS  Guests: right floating column x6
```

**`gridLayout`（800）/ `VideoFixedGrid9Seats` — 竖屏固定等分 3×3 宫格，9 个麦位。**
9 个槽位从一开始就全部绘制且保持不变，空槽位留白；布局不随麦位数变化重新排布。

```
┌────┬────┬────┐
│ 1  │ 2  │ 3  │
├────┼────┼────┤
│ 4  │ 5  │ 6  │
├────┼────┼────┤
│ 7  │ 8  │ 9  │
└────┴────┴────┘
(always 3x3, empty slots stay blank)
```

**`columnLayout`（801）/ `VideoFixedFloat7Seats` — 左侧大窗 + 右侧竖列麦位，7 个麦位（1 主播 + 6 观众）。**
左侧大窗（约 77% 宽度、全屏高度）为主区域，右侧 6 个小窗按单列垂直排列，槽位固定且并排显示。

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
Main: left large window  VS  Guests: right column x6
```

#### 发送弹幕、点赞与礼物

```dart
await player.joinChannel(liveID); // 弹幕、点赞、礼物需要先进入直播间

final barrage = BarrageStore.create(liveID); // liveID：直播间 ID
await barrage.sendTextMessage(text: 'Hello!', extensionInfo: {'color': '#FF0000'});
await barrage.sendCustomMessage(businessID: 'gift-animation', data: '{"id":1}');

await LikeStore.create(liveID).sendLike(1);

final gift = GiftStore.create(liveID);
await gift.refreshUsableGifts();
await gift.sendGift(giftID: 'gift-1', count: 1);
```

弹幕消息列表在 `barrage.barrageState.messageList`，可用礼物在 `gift.giftState`。

#### 管理观众与成员

```dart
final audience = LiveAudienceStore.create(liveID); // liveID：直播间 ID
await audience.fetchAudienceList();
await audience.setAdministrator(userID); // userID：目标用户 ID
await audience.kickUserOutOfRoom(userID);
```

- 观众状态见 `liveAudienceState`：`audienceList`、`audienceCount`、`adminList`、`messageBannedUserList`。
- `setAdministrator` / `revokeAdministrator` 设置与撤销管理员，`kickUserOutOfRoom` 踢人，`disableSendMessage` 禁言。
- 成员进出事件通过 `LiveAudienceListener` 接收。

#### 连麦与 PK

```dart
final coGuest = CoGuestStore.create(liveID); // liveID：直播间 ID
await coGuest.applyForSeat(seatIndex: 0, timeout: 30);
await coGuest.disconnect();

final coHost = CoHostStore.create(liveID);
await coHost.requestHostConnection(
  targetHostLiveID: otherLiveID, // otherLiveID：对方直播间 ID
  layoutTemplate: CoHostLayoutTemplate.hostVideoLandscapeFixed2Seats,
  timeout: 30,
);

final battle = BattleStore.create(liveID);
await battle.requestBattle(
  config: BattleConfig(duration: 300, needResponse: true),
  userIDList: [otherHostUserID], // otherHostUserID：对方主播 ID
  timeout: 30,
);
```

- 观众连麦：`CoGuestStore` 的 `applyForSeat` / `cancelApplication` 申请与取消，`acceptApplication` / `rejectApplication` 处理申请，`inviteToSeat` 邀请，`disconnect` 下麦。
- 主播跨房连麦：`CoHostStore` 的 `requestHostConnection`、`cancelHostConnection`、`acceptHostConnection`、`rejectHostConnection`、`exitHostConnection`。
- PK 对战：`BattleStore` 的 `requestBattle`、`cancelBattleRequest`、`acceptBattle`、`rejectBattle`、`exitBattle`。

### 语聊房

#### 创建语聊房

房主创建语聊房并打开麦克风；成员用 `join(liveID)` 进入、`leave()` 离开，房主用
`end(liveID)` 结束。

```dart
final lounge = VoiceLounge();
lounge.addListener(LoungeListener(
  loungeError: (code, message) => print('$code: $message'),
));
lounge.create(LoungeInfo(liveName: 'Late night chat', seatCount: 8));

await DeviceStore.shared.openLocalMicrophone();

final anotherLounge = VoiceLounge();
anotherLounge.join(liveID); // liveID：语聊房 ID
```

`VoiceLounge` 的方法都是同步 `void` 调用：通过 `lounge.state` 观察状态，通过 `LoungeListener`
处理错误。`updateLoungeInfo`、`setMetaData` 与 `deleteMetaData` 用于管理语聊房信息。

#### 邀请上麦与麦位管理

语聊房常见玩法包括邀请听众上麦、调整麦位、锁定或静音麦位：

```dart
final coGuest = CoGuestStore.create(liveID);
await coGuest.inviteToSeat(inviteeID: 'bob', seatIndex: 2, timeout: 30); // 邀请听众上麦
await coGuest.acceptApplication('bob'); // 同意听众的上麦申请

final seats = LiveSeatStore.create(liveID);
await seats.moveUserToSeat(userID: 'bob', targetIndex: 3); // 移动麦位
await seats.kickUserOutOfSeat('bob'); // 踢下麦
await seats.lockSeat(4); // 锁定麦位
await seats.setSeatMode(SeatMode.apply); // 自由上麦 / 申请上麦模式
```

- 申请与邀请：`applyForSeat`、`cancelApplication`、`acceptApplication` / `rejectApplication`、`inviteToSeat`、`cancelInvitation`、`acceptInvitation` / `rejectInvitation`。
- 麦位管理：`takeSeat`、`leaveSeat`、`moveUserToSeat`（可配 `MoveSeatPolicy`）、`kickUserOutOfSeat`、`lockSeat` / `unlockSeat`、`muteMicrophone` / `unmuteMicrophone`、`closeRemoteMicrophone`。
- `setSeatMode(SeatMode.free | SeatMode.apply)` 控制听众能否自由上麦；`setFeaturedHost` 可设置主咖。

### 聊天

#### 发送并加载聊天消息

```dart
final input = MessageInputStore.create(conversationID: 'c2c_bob');
await input.sendMessage(payload: const TextSendMessagePayload(text: 'Hi Bob'));

final list = MessageListStore.create(conversationID: 'c2c_bob');
await list.loadMessages();
final messages = list.state.messageList.value;
```

加载更早的消息用 `loadOlderMessages()`，`state.hasOlderMessages` 表示是否还有更多消息。
其他消息负载还有 `ImageSendMessagePayload`、`AudioSendMessagePayload`、
`VideoSendMessagePayload`、`FileSendMessagePayload`、`CustomSendMessagePayload`
和 `FaceSendMessagePayload`；`SendMessageOption` 支持 @ 提醒、引用消息、已读回执与离线推送信息。
对已有消息的操作使用 `MessageActionStore.create(message)`。

#### 加载会话列表

```dart
final conversations = ConversationListStore.create();
await conversations.loadConversations();
await conversations.loadMoreConversations();
final list = conversations.state.conversationList.value;
```

`state` 还提供 `hasMoreConversations` 与 `totalUnreadCount`。单个会话用 `markConversation`、
`deleteConversation`、`pinConversation`、`clearConversationUnreadCount` 与 `setConversationDraft` 管理。

#### 管理联系人与群组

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

- 联系人状态见 `ContactStore.shared.state`：`friendList`、`friendApplicationList`、`blackList`。
- 群组状态见 `GroupStore.shared.state`：`joinedGroupList`、`applicationList`；群成员见 `GroupMemberStore.state.memberList`。
- 群事件通过 `GroupStore.shared.groupEventStream` 接收。

#### 搜索用户、群组与消息

```dart
final search = SearchStore.create();
await search.search(keywordList: ['alice']);
final users = search.state.userList.value;
```

搜索结果按类型分组放在 `state`：`userList`、`friendList`、`groupList`、`groupMemberList`
与 `messageResults`；加载下一页用 `searchMore`。

### 会议

#### 创建并加入会议

```dart
await DeviceStore.shared.openLocalMicrophone();
await DeviceStore.shared.openLocalCamera('camera_front');

await RoomStore.shared.createAndJoinRoom(
  roomID: 'room_1', // roomID：会议 ID
  roomType: RoomType.standard,
  options: CreateRoomOptions(roomName: 'Weekly sync'),
);

final participants = RoomParticipantStore.create('room_1');
await participants.getParticipantList(null);
await participants.setAdmin(userID); // userID：目标用户 ID
```

- `joinRoom` 加入已有会议，`leaveRoom` 离开，`endRoom` 结束会议。
- `RoomParticipantStore.create(roomID)` 管理参会成员：`getParticipantList`、`promoteAudienceToParticipant`、`setAdmin`、`kickUser`、`disableAllMessages` 等；成员状态在 `state`：`participantList`、`audienceList`、`localParticipant`。
- 会议事件通过 `RoomListener` 与 `RoomParticipantListener` 接收。

#### 渲染参会成员画面

```dart
final participants = RoomParticipantStore.create('room_1');
await participants.getParticipantList(null);
final participant = participants.state.participantList.value.first;

final controller = RoomParticipantController.create(
  streamType: VideoStreamType.camera,
  participant: participant,
);
```

把 `RoomParticipantWidget(controller: controller)` 放入 widget 树即可渲染该成员的画面。
用 `updateStreamType` 在摄像头与屏幕共享之间切换，用 `updateParticipant` 切换显示的成员。

#### 预定会议

```dart
await RoomStore.shared.scheduleRoom(
  roomID: 'room_2', // roomID：会议 ID
  options: ScheduleRoomOptions(
    roomName: 'Weekly sync',
    scheduleStartTime: startTime, // startTime：开始时间戳（秒）
    scheduleEndTime: endTime, // endTime：结束时间戳（秒）
    scheduleAttendees: ['bob'],
  ),
);
```

预定会议列表在 `RoomStore.shared.state.scheduledRoomList`，通过 `getScheduledRoomList`、
`updateScheduledRoom`、`cancelScheduledRoom`、`addScheduledAttendees` 与 `removeScheduledAttendees` 管理。

### 通用能力

#### 调节音量与切换设备

```dart
final devices = DeviceStore.shared;
devices.setMicrophoneVolume(80);
devices.setSpeakerVolume(60);
devices.setCurrentSpeaker(devices.state.speakerList.value.first);
devices.setCurrentCamera(devices.state.cameraList.value.first);
```

- 音量在 `state.microphoneVolume` 与 `state.speakerVolume`，当前设备在 `state.currentMicrophone`、`state.currentSpeaker`、`state.currentCamera`。
- 设备列表在 `state.microphoneList`、`state.speakerList`、`state.cameraList`；麦克风设备仅桌面端可选。
- `switchCamera` 切换摄像头，`updateVideoQuality` 调整画质。

#### 开启美颜

```dart
final beauty = BaseBeautyStore.shared;
beauty.setSmoothLevel(0.5);
beauty.setWhitenessLevel(0.5);
beauty.setRuddyLevel(0.3);
```

当前档位在 `baseBeautyState`：`smoothLevel`、`whitenessLevel`、`ruddyLevel`；`reset()` 恢复默认。

#### 设置音效

```dart
final effect = AudioEffectStore.shared;
effect.setAudioChangerType(AudioChangerType.child);
effect.setAudioReverbType(AudioReverbType.ktv);
effect.setVoiceEarMonitorEnable(true);
effect.setVoiceEarMonitorVolume(60);
```

当前设置在 `audioEffectState`：`audioChangerType`、`audioReverbType`、`isEarMonitorOpened`、`earMonitorVolume`；`reset()` 恢复默认。

#### 播放背景音乐

```dart
final music = MusicStore.create(liveID: liveID); // liveID：直播间 ID
await music.startPlay(AudioMusicParam(path: musicURL)); // musicURL：音乐文件路径或 URL
music.setMusicVolume(60);
music.pausePlay();
music.resumePlay();
music.stopPlay();
```

播放状态在 `musicState`：`playStatus`、`playProgress`、`totalDuration`、`musicVolume`。
`seek` 跳转进度，`setPitch` 调整音调；播放完成与错误通过 `MusicListener` 接收。

## 错误处理

多数接口通过返回结果报告失败：

```dart
final result = await AtomicPlayer().joinChannel(liveID); // liveID：直播间 ID
if (!result.isSuccess) {
  print('code=${result.errorCode}, message=${result.errorMessage}');
}
```

返回 `void` 的接口（如 `AtomicPlayer.startPlay`、`AtomicPusher.startPush`
和 `VoiceLounge` 的方法）通过 `PlayerListener`、`PusherListener`、`LoungeListener`
报告错误；`DeviceState` 以 `ValueListenable<DeviceError>` 暴露
`microphoneLastError` / `cameraLastError`。`callExperimentalAPI` 接收
`ExperimentalAPICallback = void Function(int code, String message, String jsonStr)`，
`subscribeExperimentalEvent` 返回的 `SubscriptionToken` 需传给 `unsubscribeExperimentalEvent`。

## 桌面端媒体混流

桌面端专属的媒体混流能力（本地转码、多源布局编辑、预览画布与场景管理）位于独立的
[`atomic_x_core_media_mixing`](https://pub.dev/packages/atomic_x_core_media_mixing) 插件，
支持 macOS 与 Windows。它是可选插件，依赖 `atomic_x_core`；本包并不依赖它。

## 相关资源

- [pub.dev 包页面](https://pub.dev/packages/atomic_x_core) — [更新日志](https://pub.dev/packages/atomic_x_core/changelog)、[历史版本](https://pub.dev/packages/atomic_x_core/versions)。
- [Dart API 参考文档](https://pub.dev/documentation/atomic_x_core/latest/) — 所有 Store、状态、枚举与 widget。
- [TRTC 控制台](https://console.cloud.tencent.com/trtc/app) 获取 `sdkAppID`、[UserSig 安全鉴权](https://cloud.tencent.com/document/product/647/17275)、[IM 控制台](https://console.cloud.tencent.com/im) 配置推送证书。
- [腾讯云 TRTC 文档中心](https://cloud.tencent.com/document/product/647) 产品文档。

## 许可证

Apache License 2.0，详见 [LICENSE](LICENSE)。

## 推荐资源

如果希望直接使用完整界面，而不自己搭建 UI，可以使用对应的 UIKit 组件：

- 直播：[`tencent_live_uikit`](https://pub.dev/packages/tencent_live_uikit)
- 会议：[`tencent_conference_uikit`](https://pub.dev/packages/tencent_conference_uikit)
- 通话：[`tencent_calls_uikit`](https://pub.dev/packages/tencent_calls_uikit)

## 联系我们

如有任何咨询或反馈，请联系 [info_rtc@tencent.com](mailto:info_rtc@tencent.com)。
