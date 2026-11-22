import 'package:material_ui/material_ui.dart';
import '../../theme/app_colors.dart';

const monthNames = [
  'Januar',
  'Februar',
  'März',
  'April',
  'Mai',
  'Juni',
  'Juli',
  'August',
  'September',
  'Oktober',
  'November',
  'Dezember',
];
bool sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

class CycleCalendar extends StatefulWidget {
  const CycleCalendar({
    super.key,
    required this.today,
    required this.periodDays,
    this.entryDays = const {},
    this.spottingDays = const {},
    this.predictedDays = const {},
    this.onDaySelected,
  });
  final DateTime today;
  final Set<DateTime> periodDays;
  final Set<DateTime> entryDays;
  final Set<DateTime> spottingDays;
  final Set<DateTime> predictedDays;
  final ValueChanged<DateTime>? onDaySelected;
  @override
  State<CycleCalendar> createState() => _CycleCalendarState();
}

class _CycleCalendarState extends State<CycleCalendar> {
  late DateTime month = DateTime(widget.today.year, widget.today.month);
  @override
  Widget build(BuildContext context) {
    final offset = month.weekday - 1;
    final count = DateTime(month.year, month.month + 1, 0).day;
    final cells = ((offset + count) / 7).ceil() * 7;
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '${monthNames[month.month - 1]} ${month.year}',
                style: const TextStyle(color: AppColors.muted),
              ),
            ),
            IconButton(
              tooltip: 'Vorheriger Monat',
              onPressed: () =>
                  setState(() => month = DateTime(month.year, month.month - 1)),
              icon: const Icon(Icons.chevron_left, size: 20),
            ),
            IconButton(
              tooltip: 'Nächster Monat',
              onPressed: () =>
                  setState(() => month = DateTime(month.year, month.month + 1)),
              icon: const Icon(Icons.chevron_right, size: 20),
            ),
          ],
        ),
        Row(
          children: [
            for (final label in ['Mo', 'Di', 'Mi', 'Do', 'Fr', 'Sa', 'So'])
              Expanded(
                child: Center(
                  child: Text(
                    label,
                    style: const TextStyle(
                      fontSize: 10,
                      color: AppColors.muted,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        for (var row = 0; row < cells ~/ 7; row++)
          Row(
            children: List.generate(7, (column) {
              final day = row * 7 + column - offset + 1;
              if (day < 1 || day > count) {
                return const Expanded(child: SizedBox(height: 34));
              }
              final date = DateTime(month.year, month.month, day);
              final period = widget.periodDays.any(
                (value) => sameDay(value, date),
              );
              final spotting = widget.spottingDays.contains(date);
              final predicted = widget.predictedDays.contains(date);
              final today = sameDay(widget.today, date);
              final tracked = widget.entryDays.any(
                (value) => sameDay(value, date),
              );
              return Expanded(
                child: Semantics(
                  label:
                      '$day. ${monthNames[month.month - 1]} ${month.year}${today ? ', Heute' : ''}${period ? ', Blutung erfasst' : ''}${spotting ? ', Schmierblutung' : ''}${predicted ? ', Geschätzter Beginn' : ''}${tracked ? ', Eintrag vorhanden' : ''}',
                  selected: today,
                  child: Center(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: widget.onDaySelected == null
                          ? null
                          : () => widget.onDaySelected!(date),
                      child: Container(
                        width: 32,
                        height: 32,
                        margin: const EdgeInsets.symmetric(vertical: 1),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: period ? AppColors.burntOrange : null,
                          border: today || predicted
                              ? Border.all(
                                  color: today
                                      ? AppColors.fontColor
                                      : AppColors.primary,
                                  width: predicted ? 2 : 1,
                                )
                              : null,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                '$day${spotting ? '·' : ''}${predicted ? '◇' : ''}',
                                maxLines: 1,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: period
                                      ? Colors.white
                                      : AppColors.fontColor,
                                ),
                              ),
                            ),
                            SizedBox(
                              height: 5,
                              child: tracked
                                  ? Container(
                                      width: 4,
                                      height: 4,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: period
                                            ? Colors.white
                                            : const Color(0xFF579F9E),
                                      ),
                                    )
                                  : null,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
      ],
    );
  }
}

class CalendarLegend extends StatelessWidget {
  const CalendarLegend({super.key});
  @override
  Widget build(BuildContext context) => const Wrap(
    spacing: 12,
    runSpacing: 6,
    children: [
      Text(
        '● Blutung erfasst',
        style: TextStyle(fontSize: 11, color: AppColors.burntOrange),
      ),
      Text('· Schmierblutung', style: TextStyle(fontSize: 11)),
      Text(
        '◇ Geschätzter Beginn',
        style: TextStyle(fontSize: 11, color: AppColors.primary),
      ),
      Text('Punkt unter Datum: Eintrag', style: TextStyle(fontSize: 11)),
    ],
  );
}
