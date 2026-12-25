import 'package:material_ui/material_ui.dart';

import '../../models/calendar_date.dart';
import '../../theme/tracking_design.dart';
import '../../viewmodels/cycle_history_view_model.dart';
import '../../widgets/cycle/cycle_calendar.dart' show monthNames;
import '../../widgets/cycle/cycle_dates.dart';
import '../../widgets/cycle/cycle_summary_card.dart' show cycleDateLabel;

part 'cycle_month_grid.dart';
part 'cycle_calendar_dialogs.dart';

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
