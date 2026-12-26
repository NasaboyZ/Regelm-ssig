import 'day_entry.dart';
import 'period_entry.dart';
import 'tracking_catalog.dart';

enum ImportChoice { local, incoming, cancel }

typedef ResolveImportConflict = Future<ImportChoice> Function(
  String field,
  String local,
  String incoming,
);

class ImportCancelled implements Exception {}

class TrackingImport {
  const TrackingImport({this.resolve});

  final ResolveImportConflict? resolve;

  Future<bool> _useIncoming(String field, String local, String incoming) async {
    if (local == incoming || resolve == null) return false;
    return switch (await resolve!(field, local, incoming)) {
      ImportChoice.local => false,
      ImportChoice.incoming => true,
      ImportChoice.cancel => throw ImportCancelled(),
    };
  }

  Future<T?> _value<T>(String field, T? local, T? incoming) async {
    if (local == null) return incoming;
    if (incoming == null || local == incoming) return local;
    return await _useIncoming(field, '$local', '$incoming') ? incoming : local;
  }

  Future<TrackingSnapshot> merge(
    TrackingSnapshot local,
    TrackingSnapshot incoming,
  ) async {
    final days = {...local.days};
    for (final day in incoming.days.values) {
      final existing = days[day.date];
      days[day.date] = existing == null ? day : await _day(existing, day);
    }
    final categories = {...local.categories};
    for (final entry in incoming.categories.entries) {
      categories[entry.key] = (await _value(
        'Kategoriename',
        categories[entry.key],
        entry.value,
      ))!;
    }
    final periods = [...local.periods];
    for (final period in incoming.periods) {
      final conflicts = periods
          .where(
            (p) =>
                p.id == period.id ||
                (!p.start.isAfter(period.end ?? period.start) &&
                    !period.start.isAfter(p.end ?? p.start)),
          )
          .toList();
      if (conflicts.isEmpty ||
          await _useIncoming(
            'Blutungseintrag',
            conflicts.map(_periodLabel).join('\n'),
            _periodLabel(period),
          )) {
        periods.removeWhere(conflicts.contains);
        periods.add(period);
      }
    }
    return TrackingSnapshot(
      days: days,
      categories: categories,
      periods: periods,
      forecastConsent: local.forecastConsent == ForecastConsent.unknown
          ? incoming.forecastConsent
          : local.forecastConsent,
    );
  }

  Future<DayEntry> _day(DayEntry local, DayEntry incoming) async {
    final date = dayKey(local.date);
    final selections = {...local.selections};
    for (final entry in incoming.selections.entries) {
      final old = selections[entry.key] ?? {};
      final group = trackingCategories
          .expand((c) => c.groups)
          .where((g) => g.id == entry.key)
          .firstOrNull;
      if (group != null &&
          group.single &&
          old.isNotEmpty &&
          entry.value.isNotEmpty) {
        String labels(Set<String> codes) => codes
            .map(
              (code) =>
                  group.options
                      .where((o) => o.code == code)
                      .firstOrNull
                      ?.label ??
                  code,
            )
            .join(', ');
        if (await _useIncoming(
          '$date · ${group.title}',
          labels(old),
          labels(entry.value),
        )) {
          selections[entry.key] = entry.value;
        }
      } else {
        selections[entry.key] = {...old, ...entry.value};
      }
    }
    final custom = {...local.customValues};
    for (final entry in incoming.customValues.entries) {
      final old = custom[entry.key] ?? [];
      custom[entry.key] = [
        ...old,
        ...entry.value.where((v) => !old.contains(v)),
      ];
    }
    final appointments = {for (final a in local.appointments) a.id: a};
    for (final a in incoming.appointments) {
      final old = appointments[a.id];
      if (old == null ||
          await _useIncoming(
            '$date · Termin',
            _appointmentLabel(old),
            _appointmentLabel(a),
          )) {
        appointments[a.id] = a;
      }
    }
    return DayEntry(
      date: local.date,
      selections: selections,
      customValues: custom,
      appointments: appointments.values.toList(),
      note:
          await _value(
            '$date · Notiz',
            local.note.trim().isEmpty ? null : local.note,
            incoming.note.trim().isEmpty ? null : incoming.note,
          ) ??
          '',
      temperature: await _value(
        '$date · Temperatur (°C)',
        local.temperature,
        incoming.temperature,
      ),
      weight: await _value(
        '$date · Gewicht (kg)',
        local.weight,
        incoming.weight,
      ),
    );
  }

  static String _periodLabel(PeriodEntry p) => [
    p.type == BleedingType.period ? 'Periode' : 'Schmierblutung',
    dayKey(p.start),
    if (p.end != null) 'bis ${dayKey(p.end!)}',
    if (p.gapBefore) 'mit Erfassungslücke',
  ].join(' ');

  static String _appointmentLabel(DayAppointment a) => [
    a.title,
    a.startsAt.toLocal().toString(),
    if (a.location.isNotEmpty) a.location,
    if (a.alarmMinutes != null) 'Erinnerung ${a.alarmMinutes} min vorher',
  ].join('\n');
}
