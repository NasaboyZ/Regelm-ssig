part of 'cycle_history_view.dart';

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
