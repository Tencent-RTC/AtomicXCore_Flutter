import 'package:flutter/material.dart';

import '../example_theme.dart';
import '../localization/app_localized.dart';
import 'remote_image.dart';

class AvatarPicker extends StatelessWidget {
  const AvatarPicker({
    super.key,
    required this.avatars,
    required this.selected,
    required this.onSelected,
  });
  final List<String> avatars;
  final String selected;
  final ValueChanged<String>? onSelected;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return Column(
      spacing: 16,
      children: [
        Semantics(
          image: true,
          label: l.profileAvatar,
          child: ClipOval(child: RemoteImage(selected, size: 100)),
        ),
        Semantics(
          hint: l.profileAvatarHint,
          child: SizedBox(
            height: 60,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: avatars.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (_, i) {
                final url = avatars[i];
                return Semantics(
                  label: l.profileAvatarOption(i + 1),
                  selected: selected == url,
                  button: true,
                  child: InkWell(
                    key: ValueKey('profile.avatar.$i'),
                    customBorder: const CircleBorder(),
                    onTap: onSelected == null ? null : () => onSelected!(url),
                    child: Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          width: 2,
                          color: selected == url ? accent : Colors.transparent,
                        ),
                      ),
                      child: ClipOval(child: RemoteImage(url, size: 50)),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}
