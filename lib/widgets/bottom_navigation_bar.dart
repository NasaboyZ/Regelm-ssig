import 'package:material_ui/material_ui.dart';

import '../theme/tracking_design.dart';

enum TrackingTab { today, calendar, history }

class AppBottomNavigationBar extends StatelessWidget {
  const AppBottomNavigationBar({
    super.key,
    required this.selectedTab,
    required this.onItemSelected,
    required this.onTransfer,
  });

  final TrackingTab selectedTab;
  final ValueChanged<TrackingTab> onItemSelected;
  final VoidCallback onTransfer;

  @override
  Widget build(BuildContext context) {
    final shadow = selectedTab == TrackingTab.today
        ? const <BoxShadow>[]
        : const [
            BoxShadow(
              color: Color(0x26260F08),
              offset: Offset(0, 4),
              blurRadius: 5,
            ),
          ];
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(24, 8, 24, 12),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 472),
          child: Row(
            children: [
              Expanded(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: TrackingColors.navigation,
                    borderRadius: BorderRadius.circular(33),
                    boxShadow: shadow,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(5),
                    child: SizedBox(
                      height: 56,
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final width = constraints.maxWidth / 3;
                          return Stack(
                            children: [
                              AnimatedPositioned(
                                duration:
                                    MediaQuery.disableAnimationsOf(context)
                                    ? Duration.zero
                                    : const Duration(milliseconds: 240),
                                curve: Curves.easeOutCubic,
                                left: width * selectedTab.index,
                                width: width,
                                top: 0,
                                bottom: 0,
                                child: const DecoratedBox(
                                  decoration: ShapeDecoration(
                                    color: TrackingColors.selection,
                                    shape: StadiumBorder(),
                                  ),
                                ),
                              ),
                              Row(
                                children: [
                                  for (final (tab, label, icon) in const [
                                    (TrackingTab.today, 'Heute', Icons.home),
                                    (
                                      TrackingTab.calendar,
                                      'Kalender',
                                      Icons.calendar_today,
                                    ),
                                    (
                                      TrackingTab.history,
                                      'Verlauf',
                                      Icons.bar_chart,
                                    ),
                                  ])
                                    Expanded(
                                      child: _NavigationItem(
                                        label: label,
                                        icon: icon,
                                        selected: selectedTab == tab,
                                        onTap: () => onItemSelected(tab),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: TrackingColors.navigation,
                  shape: BoxShape.circle,
                  boxShadow: shadow,
                ),
                child: SizedBox.square(
                  dimension: 66,
                  child: _NavigationItem(
                    label: 'Datenübertragung',
                    icon: Icons.qr_code_scanner,
                    onTap: onTransfer,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavigationItem extends StatelessWidget {
  const _NavigationItem({
    required this.label,
    required this.icon,
    this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool? selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: label,
    onTap: onTap,
    child: ExcludeSemantics(
      child: Tooltip(
        message: label,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: onTap,
            child: Center(
              child: Icon(icon, color: TrackingColors.paper, size: 28),
            ),
          ),
        ),
      ),
    ),
  );
}
