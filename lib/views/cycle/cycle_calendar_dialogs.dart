part of 'cycle_history_view.dart';

void _showLegend(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: TrackingColors.paper,
    barrierColor: TrackingColors.navigation.withValues(alpha: .48),
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('Kalenderlegende', style: TrackingType.title(26)),
                ),
                IconButton(
                  tooltip: 'Legende schliessen',
                  onPressed: () => Navigator.pop(context),
                  style: IconButton.styleFrom(
                    backgroundColor: TrackingColors.lavender,
                  ),
                  icon: const Icon(Icons.close, color: TrackingColors.ink),
                ),
              ],
            ),
            const _LegendRow(
              symbol: _PeriodSwatch(forecast: false),
              title: 'Periode',
              body: 'An diesen Tagen hast du deine Periode eingetragen.',
            ),
            const _LegendRow(
              symbol: _PeriodSwatch(forecast: true),
              title: 'Erwartete Periode',
              body: 'Die gestrichelte Linie zeigt eine Vorhersage. Die Tage können abweichen.',
            ),
            const _LegendRow(
              symbol: Icon(
                Icons.circle,
                size: 10,
                color: TrackingColors.violet,
              ),
              title: 'Eintrag',
              body:
                  'Du hast zum Beispiel deine Stimmung oder Schmerzen erfasst.',
            ),
            const _LegendRow(
              symbol: Icon(
                Icons.circle_outlined,
                size: 34,
                color: TrackingColors.ink,
              ),
              title: 'Heute',
              body: 'Der Ring markiert den heutigen Tag.',
            ),
          ],
        ),
      ),
    ),
  );
}

class _LegendRow extends StatelessWidget {
  const _LegendRow({
    required this.symbol,
    required this.title,
    required this.body,
  });

  final Widget symbol;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 20),
    child: Row(
      children: [
        SizedBox(width: 48, child: Center(child: symbol)),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TrackingType.body(17, weight: FontWeight.w600),
              ),
              const SizedBox(height: 3),
              Text(
                body,
                style: TrackingType.body(14, color: TrackingColors.muted),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _MonthPicker extends StatefulWidget {
  const _MonthPicker({required this.month});
  final DateTime month;
  @override
  State<_MonthPicker> createState() => _MonthPickerState();
}

class _MonthPickerState extends State<_MonthPicker> {
  late int year = widget.month.year;
  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Monat wählen'),
    content: SizedBox(
      width: 320,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: 'Vorheriges Jahr',
                  onPressed: () => setState(() => year--),
                  icon: const Icon(Icons.chevron_left),
                ),
                Expanded(child: Text('$year', textAlign: TextAlign.center)),
                IconButton(
                  tooltip: 'Nächstes Jahr',
                  onPressed: () => setState(() => year++),
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
            for (var row = 0; row < 4; row++)
              Row(
                children: [
                  for (var col = 0; col < 3; col++)
                    Expanded(
                      child: TextButton(
                        onPressed: () => Navigator.pop(
                          context,
                          DateTime(year, row * 3 + col + 1),
                        ),
                        child: Text(_shortMonths[row * 3 + col]),
                      ),
                    ),
                ],
              ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Abbrechen'),
      ),
    ],
  );
}
