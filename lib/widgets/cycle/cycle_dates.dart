import 'package:material_ui/material_ui.dart';

import '../../models/calendar_date.dart';
import '../../models/cycle_summary.dart';
import '../../theme/tracking_design.dart';
import 'cycle_calendar.dart' show monthNames;

const weekdays = ['Mo', 'Di', 'Mi', 'Do', 'Fr', 'Sa', 'So'];
const shortMonths = [
  'Jan.',
  'Feb.',
  'März',
  'Apr.',
  'Mai',
  'Juni',
  'Juli',
  'Aug.',
  'Sep.',
  'Okt.',
  'Nov.',
  'Dez.',
];

String shortCycleDate(DateTime date) =>
    '${date.day}. ${shortMonths[date.month - 1]}';

String cycleRange(DateTime start, DateTime end, {bool short = false}) {
  final months = short ? shortMonths : monthNames;
  final startLabel = '${start.day}. ${months[start.month - 1]}';
  final endLabel = '${end.day}. ${months[end.month - 1]}';
  if (start.year != end.year) {
    return '$startLabel ${start.year} – $endLabel ${end.year}';
  }
  if (start == end) return startLabel;
  if (!short && start.month == end.month) return '${start.day}.–$endLabel';
  return '$startLabel – $endLabel';
}

String daysLabel(int days) => '$days ${days == 1 ? 'Tag' : 'Tage'}';

class RecordedCycleRow extends StatelessWidget {
  const RecordedCycleRow({
    super.key,
    required this.cycle,
    required this.summary,
    this.onTap,
  });

  final RecordedCycle cycle;
  final CycleSummary summary;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final periodLength = cycle.period.end == null
        ? null
        : calendarDaysBetween(cycle.start, cycle.period.end!) + 1;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  cycleRange(cycle.start, cycle.end, short: true),
                  style: TrackingType.body(17, weight: FontWeight.w600),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  daysLabel(cycle.length),
                  style: TrackingType.body(16, weight: FontWeight.w600),
                  textAlign: TextAlign.end,
                ),
              ),
              const Icon(
                Icons.chevron_right,
                color: TrackingColors.muted,
                size: 19,
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            periodLength == null
                ? 'Periodenende offen'
                : '${daysLabel(periodLength)} Periode',
            style: TrackingType.body(14, color: TrackingColors.muted),
          ),
          const SizedBox(height: 6),
          ExcludeSemantics(
            child: LayoutBuilder(
              builder: (context, constraints) {
                // Keep a readable sample of the start for unusually long cycles.
                final count = cycle.length.clamp(
                  1,
                  (constraints.maxWidth / 8).floor().clamp(1, 42),
                );
                return Row(
                  children: [
                    for (var index = 0; index < count; index++) ...[
                      if (index > 0) const SizedBox(width: 3.3),
                      Expanded(
                        child: _TimelineDay(
                          period: summary.periodDays.contains(
                            addCalendarDays(cycle.start, index),
                          ),
                          entry: summary.entryDays.contains(
                            addCalendarDays(cycle.start, index),
                          ),
                        ),
                      ),
                    ],
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _TimelineDay extends StatelessWidget {
  const _TimelineDay({required this.period, required this.entry});

  final bool period;
  final bool entry;

  @override
  Widget build(BuildContext context) => Container(
    height: 22,
    decoration: const ShapeDecoration(
      shape: StadiumBorder(),
      color: TrackingColors.timeline,
    ),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (period)
          const _Dot(size: 7, color: TrackingColors.clay)
        else
          const SizedBox(height: 7),
        const SizedBox(height: 3),
        if (entry)
          const _Dot(size: 5, color: TrackingColors.entry)
        else
          const SizedBox(height: 5),
      ],
    ),
  );
}

class _Dot extends StatelessWidget {
  const _Dot({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: DecoratedBox(
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    ),
  );
}
