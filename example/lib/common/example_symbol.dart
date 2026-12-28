import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Keep SF Symbols on iOS. Other platforms use Flutter's bundled icons.
enum ExampleSymbol {
  link('link', Icons.link),
  battle('flag.2.crossed', Icons.flag_outlined),
  back('chevron.backward', Icons.arrow_back_ios_new_rounded),
  clear('xmark.circle.fill', Icons.cancel),
  profile('person.crop.circle.fill', Icons.account_circle),
  randomName('dice.fill', Icons.casino_rounded);

  const ExampleSymbol(this.systemName, this.icon);
  final String systemName;
  final IconData icon;
}

class SymbolIcon extends StatelessWidget {
  const SymbolIcon(
    this.symbol, {
    super.key,
    this.size = 24,
    this.color,
    this.semanticLabel,
  });
  final ExampleSymbol symbol;
  final double size;
  final Color? color;
  final String? semanticLabel;

  static const _symbols = MethodChannel('live.example/symbols');
  static final _images = <ExampleSymbol, Future<Uint8List?>>{};

  @override
  Widget build(BuildContext context) {
    final fallback = Icon(
      symbol.icon,
      color: color,
      size: size,
      semanticLabel: semanticLabel,
    );
    if (Theme.of(context).platform != TargetPlatform.iOS) return fallback;
    return FutureBuilder<Uint8List?>(
      key: ValueKey(symbol),
      future: _images.putIfAbsent(
        symbol,
        () => _symbols.invokeMethod<Uint8List>(symbol.systemName),
      ),
      builder: (context, snapshot) {
        final data = snapshot.data;
        if (data == null) return fallback;
        return Image.memory(
          data,
          width: size,
          height: size,
          fit: BoxFit.contain,
          color: color ?? IconTheme.of(context).color,
          semanticLabel: semanticLabel,
          excludeFromSemantics: semanticLabel == null,
          errorBuilder: (_, _, _) => fallback,
        );
      },
    );
  }
}
