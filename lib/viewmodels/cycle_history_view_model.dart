import '../models/calendar_date.dart';
import 'cycle_view_model.dart';

/// Calendar navigation and data stay independent of Flutter widgets.
class CycleHistoryViewModel extends CycleViewModel {
  CycleHistoryViewModel({
    super.repository,
    super.calculator,
    super.clock,
    Set<DateTime> periodDays = const {},
    Set<DateTime> predictedDays = const {},
    Set<DateTime> entryDays = const {},
  }) : _periodDays = Set.unmodifiable(periodDays.map(localDay)),
       _predictedDays = Set.unmodifiable(predictedDays.map(localDay)),
       _entryDays = Set.unmodifiable(entryDays.map(localDay)) {
    final now = today;
    _month = DateTime(now.year, now.month);
  }

  final Set<DateTime> _periodDays;
  final Set<DateTime> _predictedDays;
  Set<DateTime> get periodDays =>
      repository == null ? _periodDays : summary.periodDays;
  Set<DateTime> get predictedDays =>
      repository == null ? _predictedDays : summary.predictedDays;
  Set<DateTime> get forecastCalendarDays {
    final start = summary.predictedNextStart;
    final duration = summary.averagePeriodLength?.round();
    if (start == null || duration == null) return predictedDays;
    return {
      for (var day = 0; day < duration; day++) addCalendarDays(start, day),
    };
  }

  Set<DateTime> get spottingDays => summary.spottingDays;
  final Set<DateTime> _entryDays;
  Set<DateTime> get entryDays =>
      repository == null ? _entryDays : summary.entryDays;

  late DateTime _month;
  DateTime? _selectedDay;
  DateTime? get selectedDay => _selectedDay;
  DateTime get today => localDay(clock());
  DateTime get month => _month;
  bool get hasEntries => periodDays.isNotEmpty || entryDays.isNotEmpty;

  void selectMonth(DateTime value) {
    final next = DateTime(value.year, value.month);
    if (next == _month) return;
    _month = next;
    notifyListeners();
  }

  void previousMonth() => selectMonth(DateTime(month.year, month.month - 1));
  void nextMonth() => selectMonth(DateTime(month.year, month.month + 1));
  void selectDay(DateTime value) {
    final day = localDay(value);
    final nextMonth = DateTime(day.year, day.month);
    if (_selectedDay == day && _month == nextMonth) return;
    _selectedDay = day;
    _month = nextMonth;
    notifyListeners();
  }

  void showToday() {
    _selectedDay = today;
    _month = DateTime(today.year, today.month);
    notifyListeners();
  }
}
