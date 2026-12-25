part of 'record_category_view.dart';

class _Measurement extends StatefulWidget {
  const _Measurement({
    required this.field,
    required this.label,
    required this.unit,
    required this.scale,
    required this.tint,
    required this.accent,
    required this.icon,
    required this.viewModel,
  });

  final String field;
  final String label;
  final String unit;
  final List<int> scale;
  final Color tint;
  final Color accent;
  final IconData icon;
  final RecordViewModel viewModel;

  @override
  State<_Measurement> createState() => _MeasurementState();
}

class _MeasurementState extends State<_Measurement> {
  late final _controller = TextEditingController(
    text: widget.viewModel.measurementInput(widget.field),
  );

  void _setSliderValue(double value) {
    final input = value.toStringAsFixed(1).replaceAll('.', ',');
    _controller.text = input;
    widget.viewModel.setMeasurement(widget.field, input);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;
    final rawValue = _controller.text;
    final error = vm.measurementError(widget.field, rawValue);
    final lower = widget.scale.first.toDouble();
    final upper = widget.scale.last.toDouble();
    final numeric = double.tryParse(rawValue.trim().replaceAll(',', '.'));
    final value = error == null && numeric != null
        ? numeric.clamp(lower, upper).toDouble()
        : (lower + upper) / 2;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: widget.tint,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 17,
                  foregroundColor: widget.accent,
                  backgroundColor: RecordColors.paper,
                  child: Icon(widget.icon, size: 20),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    widget.label,
                    style: recordSection.copyWith(fontSize: 20),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _stepButton(
                  Icons.remove,
                  '${widget.label} verringern',
                  vm.canEdit && value > lower
                      ? () => _setSliderValue((value - .1).clamp(lower, upper))
                      : null,
                ),
                Expanded(
                  child: TextFormField(
                    key: ValueKey(widget.field),
                    controller: _controller,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    style: TextStyle(
                      color: widget.accent,
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                    ),
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                      signed: true,
                    ),
                    onChanged: (input) =>
                        vm.setMeasurement(widget.field, input),
                    decoration: InputDecoration(
                      hintText: '— ${widget.unit}',
                      suffixText: rawValue.isEmpty ? null : widget.unit,
                      suffixStyle: TextStyle(
                        color: widget.accent,
                        fontWeight: FontWeight.w700,
                      ),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 12,
                      ),
                    ),
                  ),
                ),
                _stepButton(
                  Icons.add,
                  '${widget.label} erhöhen',
                  vm.canEdit && value < upper
                      ? () => _setSliderValue((value + .1).clamp(lower, upper))
                      : null,
                ),
              ],
            ),
            if (error != null)
              Text(
                error,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: 5,
                activeTrackColor: widget.accent.withValues(alpha: .24),
                inactiveTrackColor: widget.accent.withValues(alpha: .24),
                thumbColor: widget.accent,
                activeTickMarkColor: Colors.transparent,
                inactiveTickMarkColor: Colors.transparent,
              ),
              child: Slider(
                value: value,
                min: lower,
                max: upper,
                divisions: ((upper - lower) * 10).round(),
                semanticFormatterCallback: (position) =>
                    '${widget.label}: ${position.toStringAsFixed(1).replaceAll('.', ',')} ${widget.unit}',
                onChanged: vm.canEdit ? _setSliderValue : null,
              ),
            ),
            SizedBox(
              height: 10,
              child: CustomPaint(
                painter: _Ruler(
                  accent: widget.accent,
                  length: widget.scale.length,
                ),
              ),
            ),
            const SizedBox(height: 6),
            if (MediaQuery.textScalerOf(context).scale(11) <= 15)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (final mark in widget.scale)
                    Text(
                      '$mark',
                      style: const TextStyle(
                        fontSize: 11,
                        color: RecordColors.muted,
                      ),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _stepButton(IconData icon, String label, VoidCallback? onPressed) =>
      IconButton(
        tooltip: label,
        style: IconButton.styleFrom(
          backgroundColor: RecordColors.paper,
          foregroundColor: widget.accent,
          minimumSize: const Size.square(44),
        ),
        onPressed: onPressed,
        icon: Icon(icon),
      );
}

class _Ruler extends CustomPainter {
  const _Ruler({required this.accent, required this.length});

  final Color accent;
  final int length;

  @override
  void paint(Canvas canvas, Size size) {
    final divisions = (length - 1) * 5;
    final paint = Paint()..color = accent.withValues(alpha: .65);
    for (var i = 0; i <= divisions; i++) {
      final x = 6 + (size.width - 12) * i / divisions;
      final height = i % 5 == 0 ? size.height : size.height * .45;
      canvas.drawLine(Offset(x, 0), Offset(x, height), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _Ruler oldDelegate) =>
      accent != oldDelegate.accent || length != oldDelegate.length;
}
