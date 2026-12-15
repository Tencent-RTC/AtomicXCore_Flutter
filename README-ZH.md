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

## 目录

- [快速开始](#快速开始)
  - [环境要求](#环境要求)
  - [安装](#安装)
- [支持平台](#支持平台)
- [核心概念](#核心概念)
  - [全局能力与场景能力](#全局能力与场景能力)
  - [操作反馈](#操作反馈)
  - [状态与事件](#状态与事件)
- [示例](#示例)
  - [准备工作](#准备工作)
    - [开通服务](#开通服务)
    - [生成 UserSig](#生成-usersig)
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
    - [开启美颜](#开启美颜)
    - [设置音效](#设置音效)
    - [屏幕共享](#屏幕共享)
    - [播放背景音乐](#播放背景音乐)
    - [调节音量与切换设备](#调节音量与切换设备)
- [错误处理](#错误处理)
- [桌面端媒体混流](#桌面端媒体混流)
- [相关资源](#相关资源)
- [许可证](#许可证)
- [推荐资源](#推荐资源)
- [联系我们](#联系我们)

## 快速开始

### 环境要求

| 项目 | 要求 |
| --- | --- |
| Dart / Flutter | Dart `>=3.4.3 <4.0.0`，Flutter `>=3.3.0` |
| 平台 | Android `minSdk 21`（`compileSdk 34`）、iOS 12.0+、macOS 11.0+、Windows（x64，Windows 10/11）、OHOS（HarmonyOS 5.0.2(14) 及以上） |

### 安装

```sh
flutter pub add atomic_x_core
```

或者在 `pubspec.yaml` 中手动添加（建议使用 [pub.dev](https://pub.dev/packages/atomic_x_core) 上的最新版本）：

```yaml
dependencies:
  atomic_x_core: ^5.4.0+1  # or the latest version on pub.dev
```

## 支持平台

| 平台 | Android | iOS | Harmony | macOS | Windows |
| --- | --- | --- | --- | --- | --- |
| 是否支持 | ✓ | ✓ | ✓ | ✓ | ✓ |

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

相关能力：

| 需求 | 用法 |
| --- | --- |
| 观察状态变化 | `ValueListenableBuilder`，或 `addListener` / `removeListener` |
| 一次性业务事件 | `PlayerListener`、`PusherListener`、`LiveAudienceListener` 等 |
| 事件流 | `loginEventStream`、`groupEventStream`、`messageEventStream` |

一次性事件使用监听器对象：`AtomicPlayer`、`AtomicPusher`、`VoiceLounge`、`CallStore` 用
`addListener` / `removeListener` 注册，其余 Store 用 `addXxxListener` / `removeXxxListener`。

## 示例

以下片段默认已导入本包：

```dart
import 'package:atomic_x_core/atomicxcore.dart';
```

### 准备工作

#### 开通服务

登录需要 `sdkAppID` 与密钥（SecretKey）。请按
[开通服务](https://cloud.tencent.com/document/product/647/105439) 文档创建应用并获取这两个值。

#### 生成 UserSig

`login` 不直接使用 SecretKey，而是使用由 `sdkAppID`、`userID` 和 SecretKey 计算出的签名 `userSig`。

| 阶段 | 生成方式 |
| --- | --- |
| 调试 | 在 TRTC 控制台的 UserSig 生成工具中生成，或参考示例代码中的 `_generateTestUserSig` 在本地生成 |
| 正式上线 | 由你的服务端生成并下发给客户端，SecretKey 只保存在服务端 |

计算方法见 [UserSig 安全鉴权](https://cloud.tencent.com/document/product/647/17275)。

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

await LoginStore.shared.login(
  sdkAppID: 1400000000,
  userID: 'alice',
  userSig: '<userSig>', // 由你的服务端生成
);
```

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
```

相关能力：

| 能力 | 说明 |
| --- | --- |
| `openLocalCamera` | 打开前置摄像头；关闭用 `closeLocalMicrophone` / `closeLocalCamera` |
| `startPush` / `stopPush` | 开始 / 结束直播，统计在 `PusherListener.liveEnded` 回调 |
| `updateConfig` | 更新名称、公告、可见性、封面、背景与分类 |
| `setMetaData` / `deleteMetaData` | 写入 / 删除直播间元数据 |
| `pusher.state` | `networkState`、`statistics`、`pusherInfo`、`totalViewerCount` |
| `release()` | 释放推流器 |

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

// 可选：需要弹幕、礼物、点赞、观众列表等房内数据时才调用。
// await player.joinChannel(liveID);
player.startPlay('livekit://liveid=$liveID'); // liveID：直播间 ID
```

相关能力：

直播预览（不进房直接 `startPlay`）要求 `sdkAppID` 开通对应套餐；未开通时返回 `the package you purchased does not support this ability`，见 [TRTC 套餐包文档](https://cloud.tencent.com/document/product/647/105439) 与 [TRTC 控制台](https://console.cloud.tencent.com/trtc/app)。

| 能力 | 说明 |
| --- | --- |
| `startPlay` | 播放直播流，不需要 `joinChannel` |
| `joinChannel` / `leaveChannel` | 仅在需要弹幕、礼物、点赞、观众列表时调用 |
| `switchStream` / `getStreamList()` | 切换 / 查看清晰度 |
| `addListener` | 监听播放错误、直播结束、被踢出 |
| `player.state` | `playbackStatus`、`statistics`、`totalViewerCount`、`metaData` |

#### 切换布局模板

更改布局使用 `CoGuestStore.setLayoutTemplate`，传入 `CoGuestLayoutTemplate` 中的常量即可；
切换后直播间内所有观众看到的排布一致。

```dart
final coGuest = CoGuestStore.create(liveID); // liveID：直播间 ID
await coGuest.setLayoutTemplate(template: CoGuestLayoutTemplate.dynamicLayout);
```

下图中的数字即 SDK 使用的麦位序号。

**`dynamicLayout`（600）— 竖屏动态等分宫格，最多 9 个麦位。**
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

**`floatLayout`（601）— 主播全屏 + 右侧悬浮麦位，7 个麦位（1 主播 + 6 观众）。**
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
```

**`gridLayout`（800）— 竖屏固定等分 3×3 宫格，9 个麦位。**
9 个槽位从一开始就全部绘制且保持不变，空槽位留白；布局不随麦位数变化重新排布。

```
┌────┬────┬────┐
│ 1  │ 2  │ 3  │
├────┼────┼────┤
│ 4  │ 5  │ 6  │
├────┼────┼────┤
│ 7  │ 8  │ 9  │
└────┴────┴────┘
```

**`columnLayout`（801）— 左侧大窗 + 右侧竖列麦位，7 个麦位（1 主播 + 6 观众）。**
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
```

#### 发送弹幕、点赞与礼物

房主和观众都可以使用弹幕、点赞与礼物。房主通过 `startPush` 开播时已自动进房，
观众需要先调用 `joinChannel`。

```dart
// 仅观众需要；房主在 startPush 后已在房内。
await player.joinChannel(liveID);

final barrage = BarrageStore.create(liveID); // liveID：直播间 ID
await barrage.sendTextMessage(text: 'Hello!', extensionInfo: {'color': '#FF0000'});
await barrage.sendCustomMessage(businessID: 'gift-animation', data: '{"id":1}');

await LikeStore.create(liveID).sendLike(1);

final gift = GiftStore.create(liveID);
await gift.refreshUsableGifts();
await gift.sendGift(giftID: 'gift-1', count: 1);
await gift.sendGift(giftID: 'gift-1', count: 1, receiver: 'bob'); // 送给房主或麦上用户
```

相关能力：

| 能力 | 说明 |
| --- | --- |
| `sendTextMessage` / `sendCustomMessage` | 发送文本 / 自定义弹幕 |
| `sendLike` | 点赞 |
| `sendGift` | 送礼；`receiver` 可指定房主或麦上用户 |
| `refreshUsableGifts` | 刷新可用礼物 |
| `barrageState.messageList` | 弹幕消息列表 |
| `giftState.usableGifts` | 可用礼物分类与列表 |
| `onReceiveGiftWithReceiver` | 收礼事件，包含收礼人 |

#### 管理观众与成员

```dart
final audience = LiveAudienceStore.create(liveID); // liveID：直播间 ID
await audience.fetchAudienceList();
await audience.setAdministrator(userID); // userID：目标用户 ID
await audience.kickUserOutOfRoom(userID);
```

相关能力：

| 能力 | 说明 |
| --- | --- |
| `fetchAudienceList` | 拉取观众列表 |
| `setAdministrator` / `revokeAdministrator` | 设置 / 撤销管理员 |
| `kickUserOutOfRoom` / `disableSendMessage` | 踢人 / 禁言 |
| `liveAudienceState` | `audienceList`、`audienceCount`、`adminList`、`messageBannedUserList` |
| `LiveAudienceListener` | 成员进出事件 |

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

相关能力：

| 能力 | 说明 |
| --- | --- |
| `CoGuestStore` | `applyForSeat`、`cancelApplication`、`acceptApplication` / `rejectApplication`、`inviteToSeat`、`disconnect` |
| `CoHostStore` | `requestHostConnection`、`cancelHostConnection`、`acceptHostConnection`、`rejectHostConnection`、`exitHostConnection` |
| `BattleStore` | `requestBattle`、`cancelBattleRequest`、`acceptBattle`、`rejectBattle`、`exitBattle` |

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

相关能力：

| 能力 | 说明 |
| --- | --- |
| `create` / `join` / `leave` / `end` | 创建、进入、离开、结束语聊房 |
| `updateLoungeInfo` | 更新语聊房信息 |
| `setMetaData` / `deleteMetaData` | 写入 / 删除语聊房元数据 |
| `lounge.state` | 语聊房状态 |
| `LoungeListener` | 错误回调 |

`VoiceLounge` 的方法都是同步 `void` 调用。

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

相关能力：

| 能力 | 说明 |
| --- | --- |
| `inviteToSeat` / `acceptInvitation` | 邀请听众上麦 / 接受邀请 |
| `applyForSeat` / `acceptApplication` | 申请上麦 / 同意申请 |
| `moveUserToSeat` | 移动麦位，可配 `MoveSeatPolicy` |
| `kickUserOutOfSeat` | 踢下麦 |
| `lockSeat` / `unlockSeat` | 锁定 / 解锁麦位 |
| `muteMicrophone` / `unmuteMicrophone` / `closeRemoteMicrophone` | 静音 / 取消静音 / 静音远端麦位 |
| `setSeatMode` | 自由上麦或申请上麦模式 |
| `setFeaturedHost` | 设置主咖 |

### 聊天

#### 发送并加载聊天消息

```dart
final input = MessageInputStore.create(conversationID: 'c2c_bob');
await input.sendMessage(payload: const TextSendMessagePayload(text: 'Hi Bob'));

final list = MessageListStore.create(conversationID: 'c2c_bob');
await list.loadMessages();
final messages = list.state.messageList.value;
```

相关能力：

| 能力 | 说明 |
| --- | --- |
| `sendMessage` | 发送消息，负载见下 |
| `loadMessages` / `loadOlderMessages` | 加载消息 / 更早的消息 |
| `state.hasOlderMessages` | 是否还有更早的消息 |
| `MessageActionStore.create(message)` | 对已有消息操作 |

其他消息负载：`ImageSendMessagePayload`、`AudioSendMessagePayload`、`VideoSendMessagePayload`、
`FileSendMessagePayload`、`CustomSendMessagePayload`、`FaceSendMessagePayload`；
`SendMessageOption` 支持 @ 提醒、引用消息、已读回执与离线推送。

#### 加载会话列表

```dart
final conversations = ConversationListStore.create();
await conversations.loadConversations();
await conversations.loadMoreConversations();
final list = conversations.state.conversationList.value;
```

相关能力：

| 能力 | 说明 |
| --- | --- |
| `loadConversations` / `loadMoreConversations` | 加载 / 加载更多会话 |
| `state.hasMoreConversations` | 是否还有更多会话 |
| `state.totalUnreadCount` | 总未读数 |
| `markConversation` / `deleteConversation` | 标记已读 / 删除会话 |
| `pinConversation` / `setConversationDraft` | 置顶 / 设置草稿 |
| `clearConversationUnreadCount` | 清除未读数 |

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

相关能力：

| 能力 | 说明 |
| --- | --- |
| `ContactStore.shared.state` | `friendList`、`friendApplicationList`、`blackList` |
| `GroupStore.shared.state` | `joinedGroupList`、`applicationList` |
| `GroupMemberStore.state.memberList` | 群成员 |
| `GroupStore.shared.groupEventStream` | 群事件 |

#### 搜索用户、群组与消息

```dart
final search = SearchStore.create();
await search.search(keywordList: ['alice']);
final users = search.state.userList.value;
```

相关能力：

| 能力 | 说明 |
| --- | --- |
| `SearchStore.state` | `userList`、`friendList`、`groupList`、`groupMemberList`、`messageResults` |
| `searchMore` | 加载下一页 |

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

相关能力：

| 能力 | 说明 |
| --- | --- |
| `createAndJoinRoom` / `joinRoom` | 创建并加入 / 加入会议 |
| `leaveRoom` / `endRoom` | 离开 / 结束会议 |
| `RoomParticipantStore.create(roomID)` | 创建成员管理实例 |
| `participants.state` | `participantList`、`audienceList`、`localParticipant` |
| `RoomListener` / `RoomParticipantListener` | 会议与成员事件 |

成员管理常用方法：`getParticipantList`、`promoteAudienceToParticipant`、`setAdmin`、`kickUser`、
`disableAllMessages`。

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

相关能力：

| 能力 | 说明 |
| --- | --- |
| `RoomParticipantWidget(controller: ...)` | 放入 widget 树渲染成员画面 |
| `updateStreamType` | 切换摄像头 / 屏幕共享 |
| `updateParticipant` | 切换显示的成员 |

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

相关能力：

| 能力 | 说明 |
| --- | --- |
| `state.scheduledRoomList` | 预定会议列表 |
| `getScheduledRoomList` | 拉取预定会议 |
| `updateScheduledRoom` / `cancelScheduledRoom` | 修改 / 取消预定 |
| `addScheduledAttendees` / `removeScheduledAttendees` | 添加 / 移除参会人 |

### 通用能力

#### 开启美颜

```dart
final beauty = BaseBeautyStore.shared;
beauty.setSmoothLevel(0.5);
beauty.setWhitenessLevel(0.5);
beauty.setRuddyLevel(0.3);
```

相关能力：

| 能力 | 说明 |
| --- | --- |
| `setSmoothLevel` / `setWhitenessLevel` / `setRuddyLevel` | 设置磨皮 / 美白 / 红润 |
| `baseBeautyState` | 当前档位 |
| `reset()` | 恢复默认 |

#### 设置音效

```dart
final effect = AudioEffectStore.shared;
effect.setAudioChangerType(AudioChangerType.child);
effect.setAudioReverbType(AudioReverbType.ktv);
effect.setVoiceEarMonitorEnable(true);
effect.setVoiceEarMonitorVolume(60);
```

相关能力：

| 能力 | 说明 |
| --- | --- |
| `setAudioChangerType` / `setAudioReverbType` | 变声 / 混响 |
| `setVoiceEarMonitorEnable` / `setVoiceEarMonitorVolume` | 耳返开关 / 音量 |
| `audioEffectState` | 当前设置 |
| `reset()` | 恢复默认 |

#### 屏幕共享

```dart
final screen = ScreenShareStore.shared;
screen.startScreenShare();
screen.stopScreenShare();
```

相关能力：

| 能力 | 说明 |
| --- | --- |
| `startScreenShare` | 开始共享；iOS 传 `iOSAppGroup`，桌面端传 `sourceId` |
| `getShareSources()` | 桌面端枚举可共享的屏幕 / 窗口 |
| `stopScreenShare` | 停止共享 |
| `state.screenStatus` | 共享状态 |

#### 播放背景音乐

```dart
final music = MusicStore.create(liveID: liveID); // liveID：直播间 ID
await music.startPlay(AudioMusicParam(path: musicURL)); // musicURL：音乐文件路径或 URL
music.setMusicVolume(60);
music.pausePlay();
music.resumePlay();
music.stopPlay();
```

相关能力：

| 能力 | 说明 |
| --- | --- |
| `startPlay` / `stopPlay` | 开始 / 停止播放 |
| `pausePlay` / `resumePlay` | 暂停 / 继续播放 |
| `setMusicVolume` | 设置音量 |
| `seek` / `setPitch` | 跳转进度 / 调整音调 |
| `musicState` | `playStatus`、`playProgress`、`totalDuration`、`musicVolume` |
| `MusicListener` | 播放完成与错误 |

#### 调节音量与切换设备

```dart
final devices = DeviceStore.shared;
devices.setMicrophoneVolume(80);
devices.setSpeakerVolume(60);
devices.setCurrentSpeaker(devices.state.speakerList.value.first);
devices.setCurrentCamera(devices.state.cameraList.value.first);
```

相关能力：

| 能力 | 说明 |
| --- | --- |
| `setMicrophoneVolume` / `setSpeakerVolume` | 设置麦克风 / 扬声器音量 |
| `setCurrentSpeaker` / `setCurrentCamera` | 切换扬声器 / 摄像头 |
| `switchCamera` | 前后摄像头切换 |
| `updateVideoQuality` | 调整画质 |
| `state.microphoneVolume` / `state.speakerVolume` | 当前音量 |
| `state.currentMicrophone` / `state.currentSpeaker` / `state.currentCamera` | 当前设备 |
| `state.microphoneList` / `state.speakerList` / `state.cameraList` | 设备列表（麦克风列表仅桌面端） |

## 错误处理

多数接口通过返回结果报告失败：

```dart
final result = await AtomicPlayer().joinChannel(liveID); // liveID：直播间 ID
if (!result.isSuccess) {
  print('code=${result.errorCode}, message=${result.errorMessage}');
}
```

错误处理方式：

| 场景 | 错误获取方式 |
| --- | --- |
| 返回 `void` 的接口（`startPlay`、`startPush`、`VoiceLounge`） | `PlayerListener`、`PusherListener`、`LoungeListener` |
| 设备错误 | `DeviceState.microphoneLastError` / `cameraLastError` |
| 实验接口 | `callExperimentalAPI`、`subscribeExperimentalEvent` / `unsubscribeExperimentalEvent` |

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
