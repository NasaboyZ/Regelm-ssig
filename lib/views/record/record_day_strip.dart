part of 'record_view.dart';

class _DayStrip extends StatefulWidget {
  const _DayStrip({required this.viewModel, required this.onSelectDay});
  final RecordViewModel viewModel;
  final ValueChanged<DateTime> onSelectDay;
  @override
  State<_DayStrip> createState() => _DayStripState();
}

class _DayStripState extends State<_DayStrip> {
  static const _dayWidth = 50.0;
  static final _firstDay = DateTime.utc(1900);
  static final _lastDay = DateTime.utc(2200);
  RecordViewModel get viewModel => widget.viewModel;
  late DateTime _lastSelection = viewModel.selectedDay;
  late final ScrollController _controller = ScrollController(
    initialScrollOffset: _indexOf(viewModel.week.first) * _dayWidth,
  );

  // UTC is used only for calendar arithmetic so DST never skips a date.
  int _indexOf(DateTime day) =>
      DateTime.utc(day.year, day.month, day.day).difference(_firstDay).inDays;

  @override
  void didUpdateWidget(covariant _DayStrip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_lastSelection == viewModel.selectedDay) return;
    _lastSelection = viewModel.selectedDay;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_controller.hasClients) return;
      final position = _controller.position;
      final start = _indexOf(viewModel.selectedDay) * _dayWidth;
      if (start >= position.pixels &&
          start + _dayWidth <= position.pixels + position.viewportDimension) {
        return;
      }
      _controller.animateTo(
        (start - (position.viewportDimension - _dayWidth) / 2).clamp(
          position.minScrollExtent,
          position.maxScrollExtent,
        ),
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(2, 6, 2, 12),
    child: Row(
      children: [
        SizedBox(
          width: 24,
          child: IconButton(
            padding: EdgeInsets.zero,
            tooltip: 'Vorherige Woche',
            icon: const Icon(Icons.chevron_left, size: 18),
            onPressed: () =>
                widget.onSelectDay(addCalendarDays(viewModel.selectedDay, -7)),
          ),
        ),
        Expanded(
          child: SizedBox(
            height: 56 + MediaQuery.textScalerOf(context).scale(12),
            child: ListView.builder(
              key: const ValueKey('record-day-strip'),
              controller: _controller,
              scrollDirection: Axis.horizontal,
              itemExtent: _dayWidth,
              itemCount: _lastDay.difference(_firstDay).inDays + 1,
              itemBuilder: (context, index) {
                final date = _firstDay.add(Duration(days: index));
                return _day(DateTime(date.year, date.month, date.day));
              },
            ),
          ),
        ),
        SizedBox(
          width: 24,
          child: IconButton(
            padding: EdgeInsets.zero,
            tooltip: 'Nächste Woche',
            icon: const Icon(Icons.chevron_right, size: 18),
            onPressed: () =>
                widget.onSelectDay(addCalendarDays(viewModel.selectedDay, 7)),
          ),
        ),
      ],
    ),
  );
  Widget _day(DateTime date) {
    final selected = date == viewModel.selectedDay;
    final tracked = viewModel.entryDays.contains(date);
    return Semantics(
      selected: selected,
      button: true,
      label:
          '${date.day}.${date.month}.${date.year}${tracked ? ', Eintrag vorhanden' : ', Keine Einträge'}',
      child: InkWell(
        key: ValueKey('record-day-${dayKey(date)}'),
        onTap: () => widget.onSelectDay(date),
        borderRadius: BorderRadius.circular(24),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Column(
            children: [
              Text(
                _weekdays[date.weekday - 1].substring(0, 2),
                style: TextStyle(
                  fontSize: 10,
                  color: selected ? RecordColors.clay : RecordColors.muted,
                ),
              ),
              const SizedBox(height: 5),
              Container(
                width: 43,
                height: 46,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected ? RecordColors.clay : null,
                  border: Border.all(
                    color: selected ? RecordColors.clay : RecordColors.line,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          '${date.day}',
                          maxLines: 1,
                          style: TextStyle(
                            fontSize: 15,
                            color: selected ? Colors.white : RecordColors.ink,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    SizedBox(
                      height: 5,
                      child: tracked
                          ? Container(
                              key: ValueKey('tracking-dot-${dayKey(date)}'),
                              width: 5,
                              height: 5,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: selected
                                    ? Colors.white
                                    : const Color(0xFF417465),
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
