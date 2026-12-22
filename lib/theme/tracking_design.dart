import 'package:material_ui/material_ui.dart';

abstract final class TrackingColors {
  static const paper = Color(0xFFFDFBF7);
  static const ink = Color(0xFF180D07);
  static const muted = Color(0xFF685D56);
  static const line = Color(0xFFE2DCD7);
  static const clay = Color(0xFFAA5328);
  static const clayText = Color(0xFF91451F);
  static const peach = Color(0xFFF7E7D9);
  static const violet = Color(0xFF57496C);
  static const entry = Color(0xFF655080);
  static const lavender = Color(0xFFEDE9F2);
  static const forecast = Color(0xFFE5DEED);
  static const day = Color(0xFFF1EDE8);
  static const timeline = Color(0xFFF0EDF1);
  static const navigation = Color(0xFF382D28);
  static const selection = Color(0xFF685A52);
  static const today = Color(0xFF231812);
}

abstract final class TrackingType {
  static TextStyle title(double size, {Color color = TrackingColors.ink}) =>
      TextStyle(
        fontFamily: 'Bricolage Grotesque',
        fontSize: size,
        height: 1.23,
        fontWeight: FontWeight.w600,
        color: color,
        letterSpacing: 0,
      );

  static TextStyle body(
    double size, {
    Color color = TrackingColors.ink,
    FontWeight weight = FontWeight.w500,
  }) => TextStyle(
    fontFamily: 'Record Inter',
    fontSize: size,
    height: 1.35,
    fontWeight: weight,
    color: color,
    letterSpacing: 0,
  );
}

class TrackingPage extends StatelessWidget {
  const TrackingPage({
    super.key,
    required this.children,
    this.padding = const EdgeInsets.fromLTRB(24, 12, 24, 20),
  });

  final List<Widget> children;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 520),
      child: ListView(padding: padding, children: children),
    ),
  );
}

class TrackingBack extends StatelessWidget {
  const TrackingBack({super.key, required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      IconButton(
        tooltip: 'Zurück',
        onPressed: onPressed,
        style: IconButton.styleFrom(
          minimumSize: const Size.square(44),
          backgroundColor: Colors.white,
          foregroundColor: TrackingColors.ink,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        icon: const Icon(Icons.arrow_back, size: 22),
      ),
      const SizedBox(width: 12),
      Flexible(
        child: Text(
          label,
          style: TrackingType.body(17, weight: FontWeight.w600),
        ),
      ),
    ],
  );
}

class TrackingButton extends StatelessWidget {
  const TrackingButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.secondary = false,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool secondary;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final style = FilledButton.styleFrom(
      minimumSize: const Size(double.infinity, 54),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      backgroundColor: secondary ? TrackingColors.lavender : TrackingColors.ink,
      foregroundColor: secondary ? TrackingColors.ink : TrackingColors.paper,
      textStyle: TrackingType.body(16, weight: FontWeight.w600),
    );
    final symbol = icon;
    if (symbol == null) {
      return FilledButton(
        onPressed: onPressed,
        style: style,
        child: Text(label),
      );
    }
    return FilledButton.icon(
      onPressed: onPressed,
      style: style,
      icon: Icon(symbol, size: 20),
      label: Text(label),
    );
  }
}

class TrackingFlowPage extends StatelessWidget {
  const TrackingFlowPage({
    super.key,
    required this.content,
    required this.actions,
    this.header,
    this.centerContent = false,
  });

  final Widget content;
  final List<Widget> actions;
  final Widget? header;
  final bool centerContent;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: TrackingColors.paper,
    body: SafeArea(
      minimum: const EdgeInsets.only(bottom: 6),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 6),
                sliver: SliverFillRemaining(
                  hasScrollBody: false,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (header case final item?) ...[
                        item,
                        const SizedBox(height: 14),
                      ],
                      if (centerContent)
                        Expanded(child: Center(child: content))
                      else ...[
                        content,
                        const Spacer(),
                      ],
                      const SizedBox(height: 14),
                      for (var index = 0; index < actions.length; index++) ...[
                        if (index != 0) const SizedBox(height: 14),
                        actions[index],
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
