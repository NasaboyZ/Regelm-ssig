import 'package:material_ui/material_ui.dart';

import '../../models/calendar_date.dart';
import '../../theme/tracking_design.dart';
import '../../viewmodels/cycle_history_view_model.dart';
import '../../widgets/cycle/cycle_calendar.dart' show monthNames;
import '../../widgets/cycle/cycle_dates.dart';
import '../../widgets/cycle/cycle_summary_card.dart' show cycleDateLabel;

const _shortMonths = [
  'Jan',
  'Feb',
  'Mär',
  'Apr',
  'Mai',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Okt',
  'Nov',
  'Dez',
];

class CycleHistoryView extends StatelessWidget {
  const CycleHistoryView({
    super.key,
    required this.viewModel,
    this.onRecordDay,
  });

  final CycleHistoryViewModel viewModel;
  final ValueChanged<DateTime>? onRecordDay;

  Future<void> _chooseMonth(BuildContext context) async {
    final selected = await showDialog<DateTime>(
      context: context,
      builder: (_) => _MonthPicker(month: viewModel.month),
    );
    if (selected != null) viewModel.selectMonth(selected);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: viewModel,
    builder: (context, _) {
      if (viewModel.isLoading) {
        return const Center(child: CircularProgressIndicator());
      }
      if (viewModel.error case final error?) {
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(error),
              TextButton(
                onPressed: viewModel.load,
                child: const Text('Erneut versuchen'),
              ),
            ],
          ),
        );
      }
      return _content(context);
    },
  );

  Widget _content(BuildContext context) {
    final month = viewModel.month;
    final today = viewModel.today;
    final selected = viewModel.selectedDay;
    final recorded = _monthRanges(viewModel.periodDays, month);
    final forecastDays = viewModel.forecastCalendarDays;
    final expected = _monthRanges(forecastDays, month);
    return TrackingPage(
      padding: const EdgeInsets.fromLTRB(5, 12, 5, 20),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 19),
          child: Row(
            children: [
              Expanded(child: Text('Kalender', style: TrackingType.title(34))),
              const SizedBox(width: 6),
              Flexible(
                child: TextButton(
                  onPressed: viewModel.showToday,
                  style: TextButton.styleFrom(
                    foregroundColor: TrackingColors.muted,
                    padding: const EdgeInsets.only(left: 8),
                    minimumSize: const Size(0, 48),
                    textStyle: TrackingType.body(
                      15,
                      color: TrackingColors.muted,
                    ),
                  ),
                  child: Text(
                    month.year == today.year && month.month == today.month
                        ? 'Heute, ${shortCycleDate(today)}'
                        : 'Heute',
                    textAlign: TextAlign.end,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            IconButton(
              tooltip: 'Vorheriger Monat',
              onPressed: viewModel.previousMonth,
              icon: const Icon(Icons.chevron_left),
            ),
            Expanded(
              child: Tooltip(
                message: 'Monat wählen',
                child: TextButton(
                  onPressed: () => _chooseMonth(context),
                  child: Text(
                    '${monthNames[month.month - 1]} ${month.year}',
                    textAlign: TextAlign.center,
                    style: TrackingType.title(24),
                  ),
                ),
              ),
            ),
            IconButton(
              tooltip: 'Nächster Monat',
              onPressed: viewModel.nextMonth,
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
        const SizedBox(height: 7),
        SizedBox(
          height: 36,
          child: Row(
            children: [
              for (final day in weekdays)
                Expanded(
                  child: Center(
                    child: Text(
                      day,
                      style: TrackingType.body(14, color: TrackingColors.muted),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const Divider(height: 1, color: TrackingColors.line),
        const SizedBox(height: 12),
        GestureDetector(
          onHorizontalDragEnd: (details) {
            if (details.primaryVelocity case final speed?
                when speed.abs() > 100) {
              if (speed > 0) {
                viewModel.previousMonth();
              } else {
                viewModel.nextMonth();
              }
            }
          },
          child: _MonthGrid(viewModel: viewModel, forecastDays: forecastDays),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 19),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 14),
              const Divider(height: 1, color: TrackingColors.line),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: Text('Perioden', style: TrackingType.title(21)),
                  ),
                  TextButton.icon(
                    onPressed: () => _showLegend(context),
                    style: TextButton.styleFrom(
                      foregroundColor: TrackingColors.violet,
                      textStyle: TrackingType.body(15, weight: FontWeight.w600),
                    ),
                    icon: const Icon(Icons.info_outline, size: 20),
                    label: const Text('Legende'),
                  ),
                ],
              ),
              for (final range in recorded)
                _PeriodRow(range: range, forecast: false),
              for (final range in expected)
                _PeriodRow(range: range, forecast: true),
              if (recorded.isEmpty && expected.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    viewModel.hasEntries
                        ? 'Keine Perioden in diesem Monat'
                        : 'Noch keine Einträge',
                    style: TrackingType.body(14, color: TrackingColors.muted),
                  ),
                ),
              if (selected != null &&
                  selected.year == month.year &&
                  selected.month == month.month &&
                  onRecordDay != null) ...[
                const SizedBox(height: 12),
                TrackingButton(
                  label: '${shortCycleDate(selected)} erfassen',
                  icon: Icons.add,
                  onPressed: () => onRecordDay!(selected),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Iterable<(DateTime, DateTime)> _monthRanges(
    Set<DateTime> dates,
    DateTime month,
  ) sync* {
    final sorted = dates.toList()..sort();
    if (sorted.isEmpty) return;
    final nextMonth = DateTime(month.year, month.month + 1);
    var start = sorted.first;
    var end = start;
    for (final date in sorted.skip(1)) {
      if (date == addCalendarDays(end, 1)) {
        end = date;
        continue;
      }
      if (!end.isBefore(month) && start.isBefore(nextMonth)) yield (start, end);
      start = end = date;
    }
    if (!end.isBefore(month) && start.isBefore(nextMonth)) yield (start, end);
  }
}

class _MonthGrid extends StatelessWidget {
  const _MonthGrid({required this.viewModel, required this.forecastDays});

  final CycleHistoryViewModel viewModel;
  final Set<DateTime> forecastDays;

  @override
  Widget build(BuildContext context) {
    final month = viewModel.month;
    final offset = month.weekday - 1;
    final count = DateTime(month.year, month.month + 1, 0).day;
    final rows = (offset + count + 6) ~/ 7;
    final rowGap = rows > 5 ? 9.0 : 17.0;
    return Column(
      children: [
        for (var row = 0; row < rows; row++) ...[
          if (row != 0) SizedBox(height: rowGap),
          SizedBox(
            height: 56,
            child: Row(
              children: [
                for (var column = 0; column < 7; column++)
                  Expanded(
                    child: _cell(
                      addCalendarDays(month, row * 7 + column - offset),
                      column,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _cell(DateTime date, int column) {
    final month = viewModel.month.month;
    if (date.month != month) return const SizedBox.shrink();
    final period = viewModel.periodDays.contains(date);
    final prediction = !period && forecastDays.contains(date);
    final marked = period || prediction;
    final today = date == viewModel.today;
    final chosen = viewModel.selectedDay == date;
    final tracked = viewModel.entryDays.contains(date);
    final spotting = viewModel.spottingDays.contains(date);
    final dates = period ? viewModel.periodDays : forecastDays;
    bool connected(int direction) {
      final neighbor = addCalendarDays(date, direction);
      return dates.contains(neighbor) &&
          (period || !viewModel.periodDays.contains(neighbor));
    }

    final previous = connected(-1);
    final next = connected(1);
    final roundedLeft = !previous;
    final roundedRight = !next;
    final continuesLeft = previous && column != 0 && date.day > 1;
    final following = addCalendarDays(date, 1);
    final continuesRight = next && column != 6 && following.month == month;
    return Semantics(
      label: [
        cycleDateLabel(date),
        if (today) 'Heute',
        if (period) 'Eingetragen',
        if (prediction) 'Vorschau',
        if (spotting) 'Schmierblutung',
        if (tracked) 'Eintrag vorhanden',
      ].join(', '),
      button: true,
      selected: chosen,
      onTap: () => viewModel.selectDay(date),
      child: ExcludeSemantics(
        child: InkWell(
          key: ValueKey('day-${date.year}-${date.month}-${date.day}'),
          onTap: () => viewModel.selectDay(date),
          borderRadius: BorderRadius.circular(28),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (marked)
                CustomPaint(
                  painter: _PeriodBand(
                    forecast: prediction,
                    roundLeft: roundedLeft,
                    roundRight: roundedRight,
                    strokeLeft: !continuesLeft,
                    strokeRight: !continuesRight,
                  ),
                ),
              if (today || chosen)
                Center(
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: period
                              ? TrackingColors.paper
                              : today
                              ? TrackingColors.ink
                              : TrackingColors.violet,
                          width: today ? 2.5 : 1.5,
                        ),
                      ),
                    ),
                  ),
                ),
              Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '${date.day}',
                    style: TrackingType.body(
                      19,
                      weight: today || chosen || marked
                          ? FontWeight.w600
                          : FontWeight.w500,
                      color: period ? TrackingColors.paper : TrackingColors.ink,
                    ),
                  ),
                ),
              ),
              if (tracked || spotting)
                Align(
                  alignment: const Alignment(0, .82),
                  child: Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: TrackingColors.violet,
                      shape: BoxShape.circle,
                      border: period
                          ? Border.all(color: TrackingColors.paper)
                          : null,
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

class _PeriodRow extends StatelessWidget {
  const _PeriodRow({required this.range, required this.forecast});

  final (DateTime, DateTime) range;
  final bool forecast;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 10),
    child: Row(
      children: [
        const SizedBox(width: 3),
        _PeriodSwatch(forecast: forecast),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            forecast ? 'Erwartet' : 'Erfasst',
            style: TrackingType.body(15, color: TrackingColors.muted),
          ),
        ),
        Expanded(
          flex: 2,
          child: Text(
            cycleRange(
              range.$1,
              range.$2,
              short: range.$1.month != range.$2.month,
            ),
            textAlign: TextAlign.end,
            style: TrackingType.body(16, weight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );
}

class _PeriodSwatch extends StatelessWidget {
  const _PeriodSwatch({required this.forecast});

  final bool forecast;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 42,
    height: 21,
    child: CustomPaint(painter: _PeriodBand(forecast: forecast)),
  );
}

class _PeriodBand extends CustomPainter {
  const _PeriodBand({
    required this.forecast,
    this.roundLeft = true,
    this.roundRight = true,
    this.strokeLeft = true,
    this.strokeRight = true,
  });

  final bool forecast;
  final bool roundLeft;
  final bool roundRight;
  final bool strokeLeft;
  final bool strokeRight;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    final radius = Radius.circular(size.shortestSide / 2);
    RRect shape(Rect rect) => RRect.fromRectAndCorners(
      rect,
      topLeft: roundLeft ? radius : Radius.zero,
      bottomLeft: roundLeft ? radius : Radius.zero,
      topRight: roundRight ? radius : Radius.zero,
      bottomRight: roundRight ? radius : Radius.zero,
    );
    canvas.drawRRect(
      shape(bounds),
      Paint()..color = forecast ? TrackingColors.forecast : TrackingColors.clay,
    );
    if (!forecast) return;
    final rect = Rect.fromLTRB(
      strokeLeft ? 1 : -2,
      1,
      strokeRight ? size.width - 1 : size.width + 2,
      size.height - 1,
    );
    final outline = Path()..addRRect(shape(rect));
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = TrackingColors.violet;
    canvas.save();
    canvas.clipRect(bounds);
    for (final metric in outline.computeMetrics()) {
      for (var start = 0.0; start < metric.length; start += 9) {
        canvas.drawPath(metric.extractPath(start, start + 5), paint);
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PeriodBand oldDelegate) =>
      oldDelegate.forecast != forecast ||
      oldDelegate.roundLeft != roundLeft ||
      oldDelegate.roundRight != roundRight ||
      oldDelegate.strokeLeft != strokeLeft ||
      oldDelegate.strokeRight != strokeRight;
}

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
              body:
                  'Die gestrichelte Linie zeigt eine Vorhersage. Die Tage können abweichen.',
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
