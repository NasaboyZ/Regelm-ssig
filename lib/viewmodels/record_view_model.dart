import 'package:flutter/foundation.dart';
import '../models/day_entry.dart';
import '../models/period_entry.dart';
import '../models/tracking_catalog.dart';
import '../repositories/tracking_repository.dart';
import '../services/appointment_reminders.dart';

sealed class RecordState {
  const RecordState();
}

class RecordLoading extends RecordState {
  const RecordLoading();
}

class RecordReady extends RecordState {
  const RecordReady();
}

class RecordSaving extends RecordState {
  const RecordSaving();
}

class RecordError extends RecordState {
  const RecordError(this.message);
  final String message;
}

class RecordViewModel extends ChangeNotifier {
  RecordViewModel({
    required this.repository,
    required this.reminders,
    DateTime? date,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now,
       _selectedDay = localDay(date ?? DateTime.now());
  final TrackingRepository repository;
  final DateTime Function() _clock;
  DateTime get today => localDay(_clock());
  final List<PeriodEntry> _periods = [];
  List<PeriodEntry> get periods => List.unmodifiable(_periods);
  int get selectedCount =>
      entry.count + _periods.where((p) => p.contains(selectedDay)).length;
  final AppointmentReminders reminders;
  RecordState _state = const RecordLoading();
  RecordState get state => _state;
  DateTime _selectedDay;
  DateTime get selectedDay => _selectedDay;
  final Map<DateTime, DayEntry> _days = {};
  final Map<String, String> _categories = {};
  final Map<String, String> _measurementInputs = {};
  TrackingSnapshot? _sessionStart;
  bool _disposed = false;
  bool _dirty = false;
  bool get isDirty => _dirty;
  bool get isSaving => _state is RecordSaving;
  bool get canEdit => _state is RecordReady;
  String? saveError;
  String? reminderWarning;
  DateTime? _savedEntryDate;
  DateTime? get savedEntryDate => _savedEntryDate;
  DayEntry get entry => _days[selectedDay] ?? DayEntry(date: selectedDay);
  Map<String, String> get customCategories => Map.unmodifiable(_categories);
  Set<DateTime> get entryDays => {
    ..._days.values.where((d) => d.hasData).map((d) => d.date),
    ..._periods.expand((p) => p.days),
  };
  List<DateTime> get week {
    final monday = DateTime(
      selectedDay.year,
      selectedDay.month,
      selectedDay.day - selectedDay.weekday + 1,
    );
    return List.generate(
      7,
      (i) => DateTime(monday.year, monday.month, monday.day + i),
    );
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  Future<void> load() async {
    _state = const RecordLoading();
    _notify();
    try {
      await repository.load();
      if (_disposed) return;
      final snapshot = repository.snapshot;
      _sessionStart ??= snapshot;
      _days
        ..clear()
        ..addAll(snapshot.days);
      _periods
        ..clear()
        ..addAll(snapshot.periods);
      _categories
        ..clear()
        ..addAll(snapshot.categories);
      _state = const RecordReady();
    } catch (_) {
      _state = const RecordError(
        'Deine Einträge konnten nicht geladen werden. Bitte versuche es erneut.',
      );
    }
    _notify();
  }

  void selectDay(DateTime value) {
    if (!canEdit) return;
    _selectedDay = localDay(value);
    _notify();
  }

  void moveWeek(int weeks) => selectDay(
    DateTime(selectedDay.year, selectedDay.month, selectedDay.day + weeks * 7),
  );
  void _change(DayEntry day) {
    if (!canEdit) return;
    _days[day.date] = day;
    _dirty = true;
    saveError = null;
    _notify();
  }

  void toggle(TrackingGroup group, String code) {
    if (!group.options.any((o) => o.code == code)) return;
    final values = Set<String>.from(entry.selections[group.id] ?? {});
    if (!values.remove(code)) {
      if (group.single) values.clear();
      values.add(code);
    }
    _change(
      entry.copyWith(selections: {...entry.selections, group.id: values}),
    );
  }

  bool hasSavedCategory(TrackingCategory category) {
    final snapshot = repository.snapshot;
    if (category.id == 'bleeding' &&
        snapshot.periods.any((period) => period.contains(selectedDay))) {
      return true;
    }
    final day = snapshot.days[selectedDay];
    if (day == null) return false;
    if (category.groups.any(
          (group) => day.selections[group.id]?.isNotEmpty ?? false,
        ) ||
        (day.customValues[category.id]?.any(
              (value) => value.trim().isNotEmpty,
            ) ??
            false)) {
      return true;
    }
    return switch (category.id) {
      'notes' => day.note.trim().isNotEmpty,
      'appointments' => day.appointments.isNotEmpty,
      'measurements' => day.temperature != null || day.weight != null,
      _ => false,
    };
  }

  String? addCategory(String title) {
    final clean = title.trim();
    if (clean.isEmpty) return 'Bitte gib einen Namen ein.';
    if ([
      ...trackingCategories.map((c) => c.title),
      ..._categories.values,
    ].any((t) => t.toLowerCase() == clean.toLowerCase())) {
      return 'Diese Kategorie gibt es bereits.';
    }
    final id = 'custom_${DateTime.now().microsecondsSinceEpoch}';
    _categories[id] = clean;
    _dirty = true;
    _notify();
    return null;
  }

  String? addCustomValue(String categoryId, String value) {
    final clean = value.trim();
    if (clean.isEmpty) return 'Bitte gib einen Eintrag ein.';
    final values = entry.customValues[categoryId] ?? [];
    if (values.any((v) => v.toLowerCase() == clean.toLowerCase())) {
      return 'Dieser Eintrag ist bereits vorhanden.';
    }
    _change(
      entry.copyWith(
        customValues: {
          ...entry.customValues,
          categoryId: [...values, clean],
        },
      ),
    );
    return null;
  }

  void removeCustomValue(String categoryId, String value) => _change(
    entry.copyWith(
      customValues: {
        ...entry.customValues,
        categoryId: (entry.customValues[categoryId] ?? [])
            .where((v) => v != value)
            .toList(),
      },
    ),
  );
  void setNote(String value) => _change(entry.copyWith(note: value));
  String measurementInput(String field) =>
      _measurementInputs['${dayKey(selectedDay)}:$field'] ??
      (field == 'temperature' ? entry.temperature : entry.weight)
          ?.toString()
          .replaceAll('.', ',') ??
      '';
  String? measurementError(String field, String input) {
    if (input.trim().isEmpty) return null;
    final value = double.tryParse(input.trim().replaceAll(',', '.'));
    if (value == null || !value.isFinite) {
      return 'Bitte gib eine gültige Zahl ein.';
    }
    if (field == 'weight' && value <= 0) {
      return 'Das Gewicht muss grösser als 0 sein.';
    }
    if (field == 'temperature' && value <= -273.15) {
      return 'Die Temperatur muss über −273,15 °C liegen.';
    }
    return null;
  }

  void setMeasurement(String field, String input) {
    _measurementInputs['${dayKey(selectedDay)}:$field'] = input;
    final value = measurementError(field, input) == null
        ? double.tryParse(input.trim().replaceAll(',', '.'))
        : null;
    _change(
      field == 'temperature'
          ? entry.copyWith(temperature: value, clearTemperature: value == null)
          : entry.copyWith(weight: value, clearWeight: value == null),
    );
  }

  void putAppointment(DayAppointment appointment) {
    if (!canEdit || appointment.title.trim().isEmpty) return;
    // Moving a date transfers the appointment and therefore its tracking dot.
    for (final day in _days.values.toList()) {
      if (day.appointments.any((a) => a.id == appointment.id)) {
        _days[day.date] = day.copyWith(
          appointments: day.appointments
              .where((a) => a.id != appointment.id)
              .toList(),
        );
      }
    }
    final targetDate = localDay(appointment.startsAt);
    final target = _days[targetDate] ?? DayEntry(date: targetDate);
    _selectedDay = targetDate;
    _change(
      target.copyWith(appointments: [...target.appointments, appointment]),
    );
  }

  void removeAppointment(String id) => _change(
    entry.copyWith(
      appointments: entry.appointments.where((a) => a.id != id).toList(),
    ),
  );
  String? putPeriod(PeriodEntry period) {
    if (!canEdit) return 'Bitte warte, bis deine Einträge geladen sind.';
    final updated = [..._periods.where((p) => p.id != period.id), period];
    final error = validatePeriods(updated, today: today);
    if (error != null) return error;
    _periods
      ..clear()
      ..addAll(updated..sort((a, b) => a.start.compareTo(b.start)));
    _dirty = true;
    saveError = null;
    _notify();
    return null;
  }

  void clearDay() {
    _measurementInputs.removeWhere(
      (key, _) => key.startsWith('${dayKey(selectedDay)}:'),
    );
    _change(DayEntry(date: selectedDay));
  }

  Future<bool> save() async {
    if (!canEdit) return false;
    final periodError = validatePeriods(_periods, today: today);
    if (periodError != null) {
      saveError = periodError;
      _notify();
      return false;
    }
    for (final input in _measurementInputs.entries) {
      if (measurementError(input.key.split(':').last, input.value) != null) {
        _selectedDay = DateTime.parse(input.key.split(':').first);
        saveError =
            'Bitte korrigiere Temperatur oder Gewicht am ausgewählten Tag.';
        _notify();
        return false;
      }
    }
    _state = const RecordSaving();
    saveError = null;
    _notify();
    final snapshot = TrackingSnapshot(
      days: {for (final d in _days.values.where((d) => d.hasData)) d.date: d},
      categories: _categories,
      periods: _periods,
      forecastConsent: repository.snapshot.forecastConsent,
    );
    try {
      await repository.save(snapshot);
    } catch (_) {
      _state = const RecordReady();
      saveError =
          'Speichern fehlgeschlagen. Deine Eingaben bleiben erhalten. Bitte versuche es erneut.';
      _notify();
      return false;
    }
    _savedEntryDate = _recordedDate(snapshot);
    reminderWarning = await reminders.synchronize(snapshot);
    _dirty = false;
    _state = const RecordReady();
    _notify();
    return true;
  }

  DateTime? _recordedDate(TrackingSnapshot saved) {
    final original = _sessionStart;
    if (original == null) return null;

    final changedDates = <DateTime>{
      for (final day in saved.days.values)
        if (!_sameDayEntry(original.days[day.date], day)) day.date,
    };
    final originalPeriods = {
      for (final period in original.periods) period.id: period,
    };
    for (final period in saved.periods) {
      if (mapEquals(originalPeriods[period.id]?.toJson(), period.toJson())) {
        continue;
      }
      changedDates.add(
        period.contains(selectedDay) ? selectedDay : period.start,
      );
    }
    if (changedDates.contains(selectedDay)) return selectedDay;
    DateTime? mostRecent;
    for (final date in changedDates) {
      if (mostRecent == null || date.isAfter(mostRecent)) mostRecent = date;
    }
    return mostRecent;
  }

  bool _sameDayEntry(DayEntry? original, DayEntry saved) {
    if (original == null ||
        original.note.trim() != saved.note.trim() ||
        original.temperature != saved.temperature ||
        original.weight != saved.weight ||
        original.appointments.length != saved.appointments.length) {
      return false;
    }
    final selectionGroups = {
      ...original.selections.keys,
      ...saved.selections.keys,
    };
    final customGroups = {
      ...original.customValues.keys,
      ...saved.customValues.keys,
    };
    final originalAppointments = {
      for (final item in original.appointments) item.id: item,
    };
    return selectionGroups.every(
          (group) => setEquals(
            original.selections[group] ?? const {},
            saved.selections[group] ?? const {},
          ),
        ) &&
        customGroups.every(
          (group) => listEquals(
            original.customValues[group] ?? const [],
            saved.customValues[group] ?? const [],
          ),
        ) &&
        saved.appointments.every(
          (item) =>
              mapEquals(originalAppointments[item.id]?.toJson(), item.toJson()),
        );
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
