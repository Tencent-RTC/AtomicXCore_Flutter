import 'package:flutter/material.dart';

import '../example_symbol.dart';
import '../example_theme.dart';

class RemoteImage extends StatelessWidget {
  const RemoteImage(this.url, {super.key, this.size});
  final String url;

  final double? size;

  @override
  Widget build(BuildContext context) {
    final placeholder = ColoredBox(
      color: groupedBackground,
      child: Center(
        child: SymbolIcon(
          ExampleSymbol.profile,
          color: const Color(0xffb8b8bd),
          size: size ?? 32,
        ),
      ),
    );
    return SizedBox.square(
      dimension: size,
      child: url.isEmpty
          ? placeholder
          : Image.network(
              url,
              key: ValueKey(url),
              fit: BoxFit.cover,
              excludeFromSemantics: true,
              cacheWidth:
                  ((size ?? 200) * MediaQuery.devicePixelRatioOf(context))
                      .round(),
              frameBuilder: (_, image, frame, _) =>
                  frame == null ? placeholder : image,
              errorBuilder: (_, _, _) => placeholder,
            ),
    );
  }
}
