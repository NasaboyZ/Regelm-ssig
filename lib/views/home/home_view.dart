import 'package:material_ui/material_ui.dart';

import '../../models/calendar_date.dart';
import '../../models/cycle_summary.dart';
import '../../theme/tracking_design.dart';
import '../../viewmodels/home_view_model.dart';
import '../../widgets/cycle/cycle_calendar.dart' show monthNames;
import '../../widgets/cycle/cycle_dates.dart';
import '../../widgets/cycle/cycle_summary_card.dart' show cycleDateLabel;

class HomeView extends StatefulWidget {
  const HomeView({
    super.key,
    required this.viewModel,
    required this.onOpenCalendar,
    required this.onRecord,
    required this.onDetails,
    this.onRecordDay,
    this.onOpenHistory,
    this.onOpenCycle,
    this.onOpenAverage,
  });

  final HomeViewModel viewModel;
  final VoidCallback onOpenCalendar;
  final VoidCallback onRecord;
  final VoidCallback onDetails;
  final ValueChanged<DateTime>? onRecordDay;
  final VoidCallback? onOpenHistory;
  final ValueChanged<RecordedCycle>? onOpenCycle;
  final ValueChanged<CycleMetric>? onOpenAverage;

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  DateTime? _selectedDay;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.viewModel,
    builder: (context, _) {
      if (widget.viewModel.isLoading) {
        return const Center(child: CircularProgressIndicator());
      }
      if (widget.viewModel.error case final error?) {
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(error),
              TextButton(
                onPressed: widget.viewModel.load,
                child: const Text('Erneut versuchen'),
              ),
            ],
          ),
        );
      }
      return _content();
    },
  );

  Widget _content() {
    final summary = widget.viewModel.summary;
    final today = summary.today;
    final first = addCalendarDays(today, -6);
    final selected = _selectedDay;
    final day =
        selected == null || selected.isBefore(first) || selected.isAfter(today)
        ? today
        : selected;
    final isToday = day == today;
    final latest = summary.completedCycles.firstOrNull;
    final month = monthNames[today.month - 1];
    final cycleDay = summary.currentCycleDay;
    final outlook = switch (summary.daysUntilPredictedStart) {
      null => 'Keine Schätzung',
      0 => 'Voraussichtlich heute',
      1 => 'Etwa morgen',
      final days when days > 1 => 'In etwa $days Tagen',
      _ => shortCycleDate(summary.predictedNextStart!),
    };
    return TrackingPage(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 20),
      children: [
        Text(
          cycleDay == null ? month : '$month   ·   Zyklustag $cycleDay',
          style: TrackingType.body(14, color: TrackingColors.muted),
        ),
        const SizedBox(height: 7),
        Text(
          summary.periodDays.contains(today)
              ? 'Periode'
              : cycleDay == null
              ? 'Noch keine Zyklusdaten'
              : 'Dein Zyklus',
          style: TrackingType.title(35),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            for (var index = 0; index < 7; index++)
              Expanded(
                child: _HomeDay(
                  date: addCalendarDays(first, index),
                  summary: summary,
                  selectedDay: day,
                  onSelect: (date) => setState(() => _selectedDay = date),
                ),
              ),
          ],
        ),
        const SizedBox(height: 22),
        const Divider(height: 1, color: TrackingColors.line),
        const SizedBox(height: 19),
        _MetricPair(
          left: _HomeMetric(
            label: 'Möglicher Eisprung',
            value: 'Keine Schätzung',
            onTap: widget.onDetails,
          ),
          right: _HomeMetric(
            label: 'Nächste Periode',
            value: outlook,
            onTap: summary.predictedNextStart == null
                ? widget.onDetails
                : widget.onOpenCalendar,
          ),
        ),
        const SizedBox(height: 17),
        const Divider(height: 1, color: TrackingColors.line),
        const SizedBox(height: 16),
        _MetricPair(
          left: _HomeMetric(
            label: 'Ø Zyklusdauer',
            average: true,
            value: summary.averageCycleLength?.round().toString() ?? '–',
            onTap: () => widget.onOpenAverage?.call(CycleMetric.cycle),
          ),
          right: _HomeMetric(
            label: 'Ø Periodendauer',
            average: true,
            value: summary.averagePeriodLength?.round().toString() ?? '–',
            onTap: () => widget.onOpenAverage?.call(CycleMetric.period),
          ),
        ),
        const SizedBox(height: 23),
        const Divider(height: 1, color: TrackingColors.line),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: Text('Letzter Zyklus', style: TrackingType.title(22)),
            ),
            TextButton(
              onPressed: widget.onOpenHistory,
              style: TextButton.styleFrom(
                foregroundColor: TrackingColors.clayText,
                textStyle: TrackingType.body(14, weight: FontWeight.w600),
                padding: const EdgeInsets.only(left: 8),
                minimumSize: const Size(0, 48),
              ),
              child: const Text('Alle ansehen', textAlign: TextAlign.end),
            ),
          ],
        ),
        const SizedBox(height: 6),
        if (latest == null)
          Text(
            'Noch kein abgeschlossener Zyklus',
            style: TrackingType.body(14, color: TrackingColors.muted),
          )
        else
          RecordedCycleRow(
            cycle: latest,
            summary: summary,
            onTap: () => widget.onOpenCycle?.call(latest),
          ),
        const SizedBox(height: 16),
        TrackingButton(
          label: isToday ? 'Heute erfassen' : '${shortCycleDate(day)} erfassen',
          icon: Icons.add,
          onPressed: isToday
              ? widget.onRecord
              : () => widget.onRecordDay?.call(day),
        ),
      ],
    );
  }
}

class _MetricPair extends StatelessWidget {
  const _MetricPair({required this.left, required this.right});
  final Widget left;
  final Widget right;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      if (MediaQuery.textScalerOf(context).scale(16) > 22 ||
          constraints.maxWidth < 275) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            left,
            const Divider(color: TrackingColors.line),
            right,
          ],
        );
      }
      return IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: left),
            const VerticalDivider(width: 1, color: TrackingColors.line),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(left: 18),
                child: right,
              ),
            ),
          ],
        ),
      );
    },
  );
}

class _HomeMetric extends StatelessWidget {
  const _HomeMetric({
    required this.label,
    required this.value,
    required this.onTap,
    this.average = false,
  });

  final String label;
  final String value;
  final VoidCallback? onTap;
  final bool average;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: EdgeInsets.fromLTRB(0, average ? 6 : 2, 6, average ? 12 : 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            style: TrackingType.body(
              average ? 14 : 13,
              color: TrackingColors.muted,
            ),
          ),
          const SizedBox(height: 4),
          if (average)
            Wrap(
              spacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  value,
                  style: TrackingType.title(33, color: const Color(0xFF281D22)),
                ),
                if (value != '–')
                  Text(
                    value == '1' ? 'Tag' : 'Tage',
                    style: TrackingType.body(16),
                  ),
              ],
            )
          else
            Text(value, style: TrackingType.body(16, weight: FontWeight.w600)),
        ],
      ),
    ),
  );
}

class _HomeDay extends StatelessWidget {
  const _HomeDay({
    required this.date,
    required this.summary,
    required this.selectedDay,
    required this.onSelect,
  });

  final DateTime date;
  final CycleSummary summary;
  final DateTime selectedDay;
  final ValueChanged<DateTime> onSelect;

  @override
  Widget build(BuildContext context) {
    final selected = date == selectedDay;
    final period = summary.periodDays.contains(date);
    final tracked = summary.entryDays.contains(date);
    final spotting = summary.spottingDays.contains(date);
    final ink = selected || period ? TrackingColors.paper : TrackingColors.ink;
    return Semantics(
      button: true,
      selected: selected,
      onTap: () => onSelect(date),
      label: [
        cycleDateLabel(date),
        if (date == summary.today) 'Heute',
        if (period) 'Periode',
        if (spotting) 'Schmierblutung',
        if (tracked) 'Eintrag vorhanden',
      ].join(', '),
      child: ExcludeSemantics(
        child: InkWell(
          onTap: () => onSelect(date),
          borderRadius: BorderRadius.circular(22),
          child: Column(
            children: [
              Text(
                weekdays[date.weekday - 1],
                style: TrackingType.body(
                  13,
                  color: selected ? TrackingColors.ink : TrackingColors.muted,
                  weight: selected ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                width: 39,
                height: 51,
                decoration: ShapeDecoration(
                  shape: const StadiumBorder(),
                  color: selected
                      ? TrackingColors.today
                      : period
                      ? TrackingColors.clay
                      : TrackingColors.day,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      height: 31,
                      child: Center(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            '${date.day}',
                            style: TrackingType.body(
                              16,
                              color: ink,
                              weight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    SizedBox.square(
                      dimension: 5,
                      child: tracked || spotting
                          ? DecoratedBox(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: selected || period
                                    ? TrackingColors.paper
                                    : TrackingColors.entry,
                              ),
                            )
                          : null,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
