import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../models/calendar_date.dart';
import '../../models/cycle_summary.dart';
import '../../theme/tracking_design.dart';
import '../../widgets/cycle/cycle_dates.dart';
import '../../widgets/cycle/cycle_summary_card.dart' show cycleDateLabel;

class RecordedCyclesView extends StatelessWidget {
  const RecordedCyclesView({
    super.key,
    required this.summary,
    required this.onCycle,
    required this.onMetric,
    required this.onSettings,
  });

  final CycleSummary summary;
  final ValueChanged<RecordedCycle> onCycle;
  final ValueChanged<CycleMetric> onMetric;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) => TrackingPage(
    children: [
      Row(
        children: [
          Expanded(child: Text('Verlauf', style: TrackingType.title(34))),
          IconButton(
            tooltip: 'Einstellungen',
            onPressed: onSettings,
            icon: const Icon(
              Icons.settings_outlined,
              color: TrackingColors.violet,
            ),
          ),
        ],
      ),
      const SizedBox(height: 14),
      Wrap(
        spacing: 10,
        runSpacing: 8,
        children: [
          ActionChip(
            label: const Text('Zyklusdauer'),
            onPressed: () => onMetric(CycleMetric.cycle),
          ),
          ActionChip(
            label: const Text('Periodendauer'),
            onPressed: () => onMetric(CycleMetric.period),
          ),
        ],
      ),
      const SizedBox(height: 18),
      if (summary.completedCycles.isEmpty)
        Text(
          'Noch kein abgeschlossener Zyklus',
          style: TrackingType.body(16, color: TrackingColors.muted),
        ),
      for (final cycle in summary.completedCycles)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: _Panel(
            padding: const EdgeInsets.all(16),
            child: RecordedCycleRow(
              cycle: cycle,
              summary: summary,
              onTap: () => onCycle(cycle),
            ),
          ),
        ),
    ],
  );
}

class CycleAverageView extends StatelessWidget {
  const CycleAverageView({
    super.key,
    required this.summary,
    required this.metric,
    required this.onBack,
    required this.onCycle,
  });

  final CycleSummary summary;
  final CycleMetric metric;
  final VoidCallback onBack;
  final ValueChanged<RecordedCycle> onCycle;

  @override
  Widget build(BuildContext context) {
    final isPeriod = metric == CycleMetric.period;
    final average = isPeriod
        ? summary.averagePeriodLength
        : summary.averageCycleLength;
    final cycles = summary.completedCycles;
    final byStart = {for (final cycle in cycles) cycle.start: cycle};
    final values = isPeriod
        ? [
            for (final period in summary.completedPeriods)
              (
                period.start,
                byStart[period.start]?.end ?? period.end!,
                calendarDaysBetween(period.start, period.end!) + 1,
                byStart[period.start],
              ),
          ]
        : [
            for (final cycle in cycles.where((cycle) => cycle.eligible))
              (cycle.start, cycle.end, cycle.length, cycle),
          ];
    final scale = values.fold(
      isPeriod ? 7 : 32,
      (longest, value) => math.max(longest, value.$3),
    );
    final count = values.length;
    final basis = isPeriod
        ? (count == 1 ? 'Periode' : 'Perioden')
        : (count == 1 ? 'Zyklus' : 'Zyklen');
    return TrackingPage(
      children: [
        TrackingBack(label: 'Verlauf', onPressed: onBack),
        const SizedBox(height: 14),
        Text(
          isPeriod ? 'Periodendauer' : 'Zyklusdauer',
          style: TrackingType.title(34),
        ),
        const SizedBox(height: 14),
        _Panel(
          color: isPeriod ? TrackingColors.peach : TrackingColors.lavender,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                average == null
                    ? 'Noch keine vollständigen Daten'
                    : 'Durchschnitt aus $count $basis',
                style: TrackingType.body(16),
              ),
              const SizedBox(height: 8),
              Text(
                average == null ? '–' : daysLabel(average.round()),
                style: TrackingType.title(46),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (values.isNotEmpty) ...[
          Text('Einzelwerte', style: TrackingType.title(24)),
          const SizedBox(height: 12),
        ],
        for (final (start, end, length, cycle) in values)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: cycle == null ? null : () => onCycle(cycle),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              cycleRange(start, end, short: true),
                              style: TrackingType.body(15),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            daysLabel(length),
                            style: TrackingType.body(
                              15,
                              weight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      ExcludeSemantics(
                        child: LinearProgressIndicator(
                          value: length / scale,
                          minHeight: 12,
                          borderRadius: BorderRadius.circular(6),
                          backgroundColor: TrackingColors.paper,
                          color: isPeriod
                              ? const Color(0xFFC87643)
                              : TrackingColors.violet,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class RecordedCycleView extends StatefulWidget {
  const RecordedCycleView({
    super.key,
    required this.cycle,
    required this.summary,
    required this.onBack,
    required this.onCalendar,
  });

  final RecordedCycle cycle;
  final CycleSummary summary;
  final VoidCallback onBack;
  final VoidCallback onCalendar;

  @override
  State<RecordedCycleView> createState() => _RecordedCycleViewState();
}

class _RecordedCycleViewState extends State<RecordedCycleView> {
  static const _pageLength = 35;
  int _page = 0;

  @override
  Widget build(BuildContext context) {
    final cycle = widget.cycle;
    final summary = widget.summary;
    final startIndex = _page * _pageLength;
    final limit = math.min(startIndex + _pageLength, cycle.length);
    final entryCount = summary.entryDays
        .where(
          (day) => !day.isBefore(cycle.start) && day.isBefore(cycle.nextStart),
        )
        .length;
    final end = cycle.period.end;
    final periodLength = end == null
        ? null
        : calendarDaysBetween(cycle.start, end) + 1;
    return TrackingPage(
      children: [
        TrackingBack(label: 'Verlauf', onPressed: widget.onBack),
        const SizedBox(height: 10),
        Text(
          cycleRange(cycle.start, cycle.end, short: true),
          style: TrackingType.title(32),
        ),
        const SizedBox(height: 8),
        Text(
          [
            if (cycle.start.year == cycle.end.year) cycle.start.year.toString(),
            daysLabel(cycle.length),
            if (periodLength != null) '${daysLabel(periodLength)} Periode',
          ].join('   ·   '),
          style: TrackingType.body(16, color: TrackingColors.muted),
        ),
        const SizedBox(height: 10),
        _Panel(
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _LabeledRow(
                label: 'Zyklustage',
                value: '${startIndex + 1} – $limit',
                labelStyle: TrackingType.title(22),
              ),
              const SizedBox(height: 14),
              LayoutBuilder(
                builder: (context, constraints) {
                  const gap = 5.0;
                  final width = (constraints.maxWidth - gap * 6) / 7;
                  return Wrap(
                    spacing: gap,
                    runSpacing: 12,
                    children: [
                      for (var index = startIndex; index < limit; index++)
                        _CycleDay(
                          width: width,
                          number: index + 1,
                          date: addCalendarDays(cycle.start, index),
                          summary: summary,
                        ),
                    ],
                  );
                },
              ),
              if (cycle.length > _pageLength)
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      tooltip: 'Vorherige Zyklustage',
                      onPressed: _page == 0
                          ? null
                          : () => setState(() => _page--),
                      icon: const Icon(Icons.chevron_left),
                    ),
                    IconButton(
                      tooltip: 'Weitere Zyklustage',
                      onPressed: limit >= cycle.length
                          ? null
                          : () => setState(() => _page++),
                      icon: const Icon(Icons.chevron_right),
                    ),
                  ],
                ),
              const SizedBox(height: 14),
              const Center(
                child: Wrap(
                  spacing: 26,
                  runSpacing: 6,
                  children: [
                    _LegendItem(label: 'Periode', color: TrackingColors.clay),
                    _LegendItem(label: 'Eintrag', color: TrackingColors.entry),
                  ],
                ),
              ),
              const Divider(height: 24, color: TrackingColors.line),
              _LabeledRow(
                label: 'Periode',
                value: cycleRange(cycle.start, end ?? cycle.start),
                color: TrackingColors.clayText,
              ),
              const SizedBox(height: 10),
              _LabeledRow(
                label: 'Weitere Einträge',
                value: entryCount == 0
                    ? 'Keine'
                    : entryCount == 1
                    ? 'an 1 Tag'
                    : 'an $entryCount Tagen',
                color: TrackingColors.violet,
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          child: ListTile(
            onTap: widget.onCalendar,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
            ),
            leading: const CircleAvatar(
              backgroundColor: TrackingColors.lavender,
              child: Icon(
                Icons.calendar_today,
                color: TrackingColors.violet,
                size: 21,
              ),
            ),
            title: Text(
              'Im Kalender ansehen',
              style: TrackingType.body(16, weight: FontWeight.w600),
            ),
            trailing: const Icon(
              Icons.chevron_right,
              color: TrackingColors.muted,
            ),
          ),
        ),
      ],
    );
  }
}

class _CycleDay extends StatelessWidget {
  const _CycleDay({
    required this.width,
    required this.number,
    required this.date,
    required this.summary,
  });

  final double width;
  final int number;
  final DateTime date;
  final CycleSummary summary;

  @override
  Widget build(BuildContext context) {
    final period = summary.periodDays.contains(date);
    final tracked =
        summary.entryDays.contains(date) || summary.spottingDays.contains(date);
    return Semantics(
      label: [
        'Zyklustag $number, ${cycleDateLabel(date)}',
        if (period) 'Periode',
        if (tracked) 'Eintrag',
      ].join(', '),
      excludeSemantics: true,
      child: Container(
        width: width,
        height: 46,
        decoration: const ShapeDecoration(
          color: TrackingColors.timeline,
          shape: StadiumBorder(),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 29,
              height: 29,
              alignment: Alignment.center,
              decoration: ShapeDecoration(
                shape: const CircleBorder(),
                color: period ? TrackingColors.clay : Colors.transparent,
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '$number',
                  style: TrackingType.body(
                    15,
                    color: period ? TrackingColors.paper : TrackingColors.ink,
                    weight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 2),
            Icon(
              Icons.circle,
              size: 6,
              color: tracked ? TrackingColors.entry : Colors.transparent,
            ),
          ],
        ),
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.color = Colors.white,
  });

  final Widget child;
  final EdgeInsets padding;
  final Color color;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(24),
    ),
    child: Padding(padding: padding, child: child),
  );
}

class _LabeledRow extends StatelessWidget {
  const _LabeledRow({
    required this.label,
    required this.value,
    this.labelStyle,
    this.color = TrackingColors.muted,
  });

  final String label;
  final String value;
  final TextStyle? labelStyle;
  final Color color;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(child: Text(label, style: labelStyle ?? TrackingType.body(15))),
      const SizedBox(width: 8),
      Flexible(
        child: Text(
          value,
          textAlign: TextAlign.end,
          style: TrackingType.body(15, color: color),
        ),
      ),
    ],
  );
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(Icons.circle, size: 10, color: color),
      const SizedBox(width: 8),
      Text(label, style: TrackingType.body(13, color: TrackingColors.muted)),
    ],
  );
}
