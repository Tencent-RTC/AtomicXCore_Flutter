import 'dart:math';

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';

import '../../common/example_symbol.dart';
import '../../common/example_theme.dart';
import '../../common/localization/app_localized.dart';
import '../../common/ui/avatar_picker.dart';
import '../../common/ui/form_body.dart';
import '../../common/ui/form_input.dart';
import '../../common/ui/notice.dart';
import '../../common/ui/page_title.dart';
import '../../common/ui/submit_button.dart';
import '../app_coordinator.dart';

class ProfileSetupPage extends StatefulWidget {
  const ProfileSetupPage({super.key});
  @override
  State<ProfileSetupPage> createState() => _ProfileSetupPageState();
}

class _ProfileSetupPageState extends State<ProfileSetupPage> {
  static final avatars = List.generate(
    20,
    (i) =>
        'https://im.sdk.qcloud.com/download/tuikit-resource/avatar/avatar_${i + 1}.png',
  );
  AppCoordinator get account => AccountScope.of(context);
  final nickname = TextEditingController();
  String? avatar;
  bool invalid = false;

  String _randomNickname() => context.l.profileNicknameFormat(
    (1000 + Random().nextInt(9000)).toString(),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (avatar != null) return;
    final user = account.store.loginState.loginUserInfo;
    final current = user?.userID == account.userId ? user : null;
    final name = current?.nickname?.trim() ?? '';
    final url = current?.avatarURL?.trim() ?? '';
    nickname.text = name.isEmpty ? _randomNickname() : name;
    avatar = url.isEmpty ? avatars.first : url;
  }

  void _saveProfile() {
    if (account.busy) return;
    final name = nickname.text.trim();
    setState(
      () => invalid =
          name.isEmpty ||
          RegExp(r'[\p{Cc}\p{Zl}\p{Zp}]', unicode: true).hasMatch(name),
    );
    if (invalid) return;
    FocusScope.of(context).unfocus();
    nickname.text = name;
    account.saveProfile(
      UserProfile(userID: account.userId, nickname: name, avatarURL: avatar),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: PageTitle.heightOf(context),
        backgroundColor: Colors.white,
        title: PageTitle(l.profileTitle),
      ),
      body: FormBody(
        top: 40,
        horizontal: 24,
        spacing: 18,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              l.profileSubtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 17, color: secondaryLabel),
            ),
          ),
          AvatarPicker(
            avatars: avatars,
            selected: avatar!,
            onSelected: account.busy
                ? null
                : (url) => setState(() => avatar = url),
          ),
          Row(
            spacing: 10,
            children: [
              Expanded(
                child: FormInput(
                  inputKey: const Key('profile.nickname'),
                  label: l.profileNicknameLabel,
                  hint: l.profileNicknamePlaceholder,
                  controller: nickname,
                  enabled: !account.busy,
                  height: 52,
                  onSubmitted: _saveProfile,
                  onChanged: (_) {
                    if (invalid) setState(() => invalid = false);
                  },
                ),
              ),
              IconButton(
                tooltip: l.profileRandomNickname,
                key: const Key('profile.random'),
                color: accent,
                icon: const SymbolIcon(ExampleSymbol.randomName, size: 28),
                onPressed: account.busy
                    ? null
                    : () {
                        nickname.text = _randomNickname();
                        setState(() => invalid = false);
                      },
              ),
            ],
          ),
          SubmitButton(
            account.busy ? l.profileSaving : l.profileComplete,
            key: const Key('profile.complete'),
            busy: account.busy,
            onSubmit: _saveProfile,
          ),
          if (invalid)
            Notice(l.profileInvalidNickname, error: true)
          else if (account.error case final e?)
            Notice(e(l), error: true),
        ],
      ),
    );
  }

  @override
  void dispose() {
    nickname.dispose();
    super.dispose();
  }
}
