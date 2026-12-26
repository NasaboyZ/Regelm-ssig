import 'package:flutter_test/flutter_test.dart';
import 'package:regelmaessig/models/day_entry.dart';
import 'package:regelmaessig/models/period_entry.dart';
import 'package:regelmaessig/models/tracking_import.dart';

void main() {
  test('merge respects single selections, unions symptoms and preserves local consent', () async {
    final date = DateTime(2026, 1, 4);
    final local = TrackingSnapshot(
      days: {
        date: DayEntry(
          date: date,
          selections: {
            'flow': {'heavy'},
            'symptoms': {'cramps'},
          },
          customValues: {
            'diary': ['Spaziergang'],
          },
        ),
      },
      forecastConsent: ForecastConsent.no,
    );
    final incoming = TrackingSnapshot(
      days: {
        date: DayEntry(
          date: date,
          selections: {
            'flow': {'light'},
            'symptoms': {'cramps', 'fatigue'},
          },
          customValues: {
            'diary': ['Spaziergang', 'Sport'],
          },
        ),
      },
      forecastConsent: ForecastConsent.yes,
    );
    final merge = TrackingImport(
      resolve: (field, local, incoming) async {
        expect(field, contains('Stärke'));
        return ImportChoice.local;
      },
    );
    final merged = await merge.merge(local, incoming);
    expect(merged.days[date]!.selections, {
      'flow': {'heavy'},
      'symptoms': {'cramps', 'fatigue'},
    });
    expect(merged.days[date]!.customValues['diary'], ['Spaziergang', 'Sport']);
    expect(merged.forecastConsent, ForecastConsent.no);
    expect((await merge.merge(merged, incoming)).toJson(), merged.toJson());
  });

  test('replacing an overlapping period preserves unrelated records', () async {
    final first = PeriodEntry(
      id: 'old',
      start: DateTime(2026, 1, 2),
      end: DateTime(2026, 1, 5),
    );
    final later = PeriodEntry(id: 'later', start: DateTime(2026, 2, 1));
    final incoming = PeriodEntry(id: 'new', start: DateTime(2026, 1, 4));
    final merged =
        await TrackingImport(resolve: (_, _, _) async => ImportChoice.incoming)
            .merge(
              TrackingSnapshot(periods: [first, later]),
              TrackingSnapshot(periods: [incoming]),
            );
    expect(merged.periods, containsAll([later, incoming]));
    expect(validatePeriods(merged.periods), isNull);
  });
}
