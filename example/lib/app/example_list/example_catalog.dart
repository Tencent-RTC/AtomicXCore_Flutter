import '../../common/localization/app_localized.dart';

enum ExampleId {
  startLive('pusher', 'broadcast'),
  liveList('list', 'list'),
  watchLive('player', 'play'),
  hostCoGuestManagement('seats', 'grid'),
  audienceCoGuest('apply', 'mic'),
  coHost('coHost', 'link'),
  battle('battle', 'flag'),
  deviceControl('devices', 'devices'),
  basicBeauty('beauty', 'sparkle'),
  audioEffect('effects', 'audio'),
  backgroundMusic('music', 'music'),
  barrage('comments', 'chat'),
  like('likes', 'heart'),
  gift('gifts', 'gift'),
  audienceManagement('audience', 'users'),
  liveStatistics('statistics', 'chart');

  const ExampleId(this.id, this.icon);
  final String id;
  final String icon;

  static Iterable<ExampleId> get basic => values.take(coHost.index);
  static Iterable<ExampleId> get advanced => values.skip(coHost.index);

  (String, String) labels(AppLocalizations l) => switch (this) {
    startLive => (l.homeStartLiveTitle, l.homeStartLiveDescription),
    liveList => (l.homeLiveListTitle, l.homeLiveListDescription),
    watchLive => (l.homeWatchLiveTitle, l.homeWatchLiveDescription),
    audienceCoGuest => (
      l.homeAudienceCoGuestTitle,
      l.homeAudienceCoGuestDescription,
    ),
    hostCoGuestManagement => (
      l.homeHostCoGuestManagementTitle,
      l.homeHostCoGuestManagementDescription,
    ),
    coHost => (l.homeCoHostTitle, l.homeCoHostDescription),
    battle => (l.homeBattleTitle, l.homeBattleDescription),
    deviceControl => (l.homeDeviceControlTitle, l.homeDeviceControlDescription),
    basicBeauty => (l.homeBasicBeautyTitle, l.homeBasicBeautyDescription),
    audioEffect => (l.homeAudioEffectTitle, l.homeAudioEffectDescription),
    backgroundMusic => (
      l.homeBackgroundMusicTitle,
      l.homeBackgroundMusicDescription,
    ),
    barrage => (l.homeBarrageTitle, l.homeBarrageDescription),
    like => (l.homeLikeTitle, l.homeLikeDescription),
    gift => (l.homeGiftTitle, l.homeGiftDescription),
    audienceManagement => (
      l.homeAudienceManagementTitle,
      l.homeAudienceManagementDescription,
    ),
    liveStatistics => (
      l.homeLiveStatisticsTitle,
      l.homeLiveStatisticsDescription,
    ),
  };
}
