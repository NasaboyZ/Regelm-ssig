import 'package:material_ui/material_ui.dart';

import '../../models/tracking_catalog.dart';
import '../../viewmodels/record_view_model.dart';
import 'record_illustration.dart';
import 'record_style.dart';

class RecordCategoryView extends StatefulWidget {
  const RecordCategoryView({
    super.key,
    required this.category,
    required this.viewModel,
    required this.appointments,
  });

  final TrackingCategory category;
  final RecordViewModel viewModel;
  final Widget appointments;

  @override
  State<RecordCategoryView> createState() => _RecordCategoryViewState();
}

class _RecordCategoryViewState extends State<RecordCategoryView> {
  bool _daily = true;
  TrackingCategory get category => widget.category;
  RecordViewModel get vm => widget.viewModel;

  @override
  Widget build(BuildContext context) {
    final standardContent = switch (category.id) {
      'measurements' => _measurements(),
      'appointments' => widget.appointments,
      'notes' => _Notes(initialValue: vm.entry.note, onChanged: vm.setNote),
      _ => _choices(),
    };
    final customValues = vm.entry.customValues[category.id] ?? const [];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        standardContent,
        if (category.id != 'bleeding' && customValues.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final value in customValues)
                  InputChip(
                    label: Text(value),
                    backgroundColor: RecordColors.lavender,
                    deleteButtonTooltipMessage: 'Eintrag entfernen',
                    onDeleted: () => vm.removeCustomValue(category.id, value),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _choices() {
    final groups = category.id == 'contraception'
        ? (_daily ? category.groups.take(2) : category.groups.skip(2))
        : category.groups;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (category.id == 'symptoms')
          Padding(
            padding: const EdgeInsets.only(bottom: 18),
            child: Text(
              'Mehrfachauswahl',
              textAlign: TextAlign.center,
              style: recordHint.copyWith(fontSize: 14, letterSpacing: -.2),
            ),
          ),
        if (category.id == 'mood') ...[
          const Center(child: RecordArt(RecordIllustration.mascot, width: 200)),
          Padding(
            padding: const EdgeInsets.only(top: 10, bottom: 16),
            child: Text(
              'Du kannst mehrere Gefühle auswählen.',
              textAlign: TextAlign.center,
              style: recordHint.copyWith(
                fontSize: 14,
                letterSpacing: -.25,
                color: const Color(0xFF726761),
              ),
            ),
          ),
        ],
        if (category.id == 'tests')
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Center(
              child: RecordArt(RecordIllustration.tests, width: 225),
            ),
          ),
        if (category.id == 'contraception')
          Padding(
            padding: const EdgeInsets.only(bottom: 22),
            child: DecoratedBox(
              decoration: const ShapeDecoration(
                color: RecordColors.control,
                shape: StadiumBorder(),
              ),
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Row(
                  children: [_tab('Täglich', true), _tab('Langfristig', false)],
                ),
              ),
            ),
          ),
        for (final group in groups) _group(group),
      ],
    );
  }

  Widget _tab(String label, bool daily) => Expanded(
    child: Semantics(
      selected: _daily == daily,
      child: TextButton(
        onPressed: () => setState(() => _daily = daily),
        style: TextButton.styleFrom(
          backgroundColor: _daily == daily ? Colors.white : null,
          foregroundColor: RecordColors.optionText,
          textStyle: recordLabel.copyWith(fontSize: 15),
          minimumSize: const Size(0, 44),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        ),
        child: Text(label, textAlign: TextAlign.center),
      ),
    ),
  );

  Widget _group(TrackingGroup group) {
    final bleeding = category.id == 'bleeding';
    if (category.id == 'mood') {
      final options = group.options;
      return Column(
        children: [
          for (final row in [
            options.take(2),
            options.skip(2).take(2),
            options.skip(4).take(3),
            options.skip(7),
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [for (final option in row) _option(group, option)],
              ),
            ),
        ],
      );
    }
    final title = switch (group.id) {
      'sti_protection' => 'Hast du dich beim Sex\nvor Infektionen geschützt?',
      'pregnancy_protection' => 'Hast du verhütet?',
      'pill' => 'Pille',
      'iud' => 'Spirale',
      _ => group.title,
    };
    return Padding(
      padding: EdgeInsets.only(
        bottom: switch (category.id) {
          'bleeding' => 17,
          'sexual' || 'tests' => 34,
          _ => 24,
        },
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title.isNotEmpty) ...[
            if (bleeding)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(child: Text(title, style: recordSection)),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      group.single ? 'Einzelauswahl' : 'Mehrfachauswahl',
                      textAlign: TextAlign.end,
                      style: recordHint,
                    ),
                  ),
                ],
              )
            else
              Text(
                title,
                textAlign: TextAlign.center,
                style: recordSection.copyWith(
                  fontSize: group.id.endsWith('_protection') ? 21 : 22,
                  letterSpacing: -.5,
                ),
              ),
            const SizedBox(height: 8),
          ],
          LayoutBuilder(
            builder: (context, constraints) {
              final scale = MediaQuery.textScalerOf(context).scale(13) / 13;
              final columns = constraints.maxWidth >= 280 * scale ? 2 : 1;
              final regularWidth =
                  (constraints.maxWidth - (columns - 1) * 8) / columns;
              return Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final option in group.options)
                    SizedBox(
                      width: group.id == 'products' ? null : regularWidth,
                      child: _option(
                        group,
                        option,
                        stretch: group.id != 'products',
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _option(
    TrackingGroup group,
    TrackingOption option, {
    bool stretch = false,
  }) {
    final selected =
        vm.entry.selections[group.id]?.contains(option.code) ?? false;
    final outlined = const {
      'clots',
      'products',
      'activities',
      'daily_methods',
      'iud',
      'implant',
      'patch',
      'ring',
      'shot',
    }.contains(group.id);
    final label = switch (option.code) {
      'protected' => 'Ja',
      'unprotected' => 'Nein',
      _ => option.label,
    };
    final icon = switch (group.id) {
      'flow' => option.code == 'spotting' ? Icons.more_horiz : Icons.water_drop,
      'symptoms' => _symptomIcon(option.code),
      _ => null,
    };
    final text = Text(
      label,
      textAlign: icon == null ? TextAlign.center : TextAlign.start,
    );
    return FilterChip(
      key: ValueKey('${group.id}-${option.code}'),
      label: stretch ? SizedBox(width: double.infinity, child: text) : text,
      avatar: icon == null
          ? null
          : Icon(icon, size: 17, color: RecordColors.clay),
      selected: selected,
      onSelected: vm.canEdit ? (_) => vm.toggle(group, option.code) : null,
      showCheckmark: false,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(icon == null ? 28 : 19),
      ),
      side: BorderSide(
        color: selected
            ? RecordColors.selectionOutline
            : outlined
            ? RecordColors.outline
            : Colors.transparent,
      ),
      selectedColor: RecordColors.selection,
      backgroundColor: outlined ? RecordColors.paper : RecordColors.control,
      labelStyle: _optionLabel(group),
      padding: EdgeInsets.symmetric(
        horizontal: group.id == 'mood' ? 13 : 6,
        vertical: group.id == 'symptoms' || group.id == 'flow' ? 15 : 10,
      ),
    );
  }

  TextStyle _optionLabel(TrackingGroup group) {
    final (size, tracking, weight, color) = switch (group.id) {
      'flow' => (14.5, -.35, FontWeight.w600, RecordColors.optionText),
      'clots' => (14.5, -.25, FontWeight.w500, RecordColors.optionText),
      'products' => (14.0, -.35, FontWeight.w500, RecordColors.optionText),
      'symptoms' => (14.5, -.35, FontWeight.w500, RecordColors.optionText),
      'mood' ||
      'sti_protection' ||
      'pregnancy_protection' ||
      'sti_test' ||
      'pregnancy_test' => (16.0, -.3, FontWeight.w600, RecordColors.optionText),
      'pill' => (15.0, -.25, FontWeight.w600, RecordColors.optionText),
      'activities' => (
        15.0,
        -.25,
        FontWeight.w500,
        RecordColors.secondaryOptionText,
      ),
      _ => (14.5, -.3, FontWeight.w500, RecordColors.secondaryOptionText),
    };
    return TextStyle(
      fontFamily: 'Record Inter',
      color: color,
      fontSize: size,
      letterSpacing: tracking,
      fontWeight: weight,
    );
  }

  Widget _measurements() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        'Ziehe den Regler oder tippe auf den Wert.',
        textAlign: TextAlign.center,
        style: recordHint.copyWith(
          fontSize: 15,
          letterSpacing: -.22,
          color: const Color(0xFF716660),
        ),
      ),
      const SizedBox(height: 20),
      _Measurement(
        field: 'temperature',
        label: 'Temperatur',
        unit: '°C',
        scale: const [35, 36, 37, 38, 39],
        tint: const Color(0xFFF8EAE1),
        accent: const Color(0xFFA74D28),
        icon: Icons.thermostat,
        viewModel: vm,
      ),
      const SizedBox(height: 16),
      _Measurement(
        field: 'weight',
        label: 'Gewicht',
        unit: 'kg',
        scale: const [40, 60, 80, 100, 120],
        tint: const Color(0xFFEDE8F1),
        accent: const Color(0xFF675579),
        icon: Icons.monitor_weight_outlined,
        viewModel: vm,
      ),
    ],
  );
}

IconData _symptomIcon(String code) => switch (code) {
  'acne' => Icons.grain,
  'bloating' => Icons.bubble_chart_outlined,
  'cramps' => Icons.close_fullscreen,
  'cravings' => Icons.restaurant_outlined,
  'discharge' => Icons.water_drop_outlined,
  'fatigue' => Icons.bedtime_outlined,
  'fever' => Icons.thermostat,
  'headache' => Icons.sick_outlined,
  'itchiness' => Icons.short_text,
  'nausea' => Icons.waves,
  'severe_pain' => Icons.bolt,
  'stomachache' => Icons.favorite_border,
  'tender_chest' => Icons.spa_outlined,
  _ => Icons.adjust,
};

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

class _Notes extends StatelessWidget {
  const _Notes({required this.initialValue, required this.onChanged});

  final String initialValue;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final lineHeight = MediaQuery.textScalerOf(context).scale(16) * 1.75;
    return Stack(
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 22),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: const Color(0xFFF7F4EE),
              border: Border.all(color: const Color(0xFFE8E3DC)),
              borderRadius: BorderRadius.circular(26),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(26),
              child: CustomPaint(
                painter: _NotebookLines(lineHeight),
                child: TextFormField(
                  key: const ValueKey('day-note'),
                  initialValue: initialValue,
                  onChanged: onChanged,
                  minLines: 14,
                  maxLines: 14,
                  textCapitalization: TextCapitalization.sentences,
                  style: const TextStyle(
                    color: RecordColors.ink,
                    fontFamily: 'Record Inter',
                    fontSize: 17,
                    fontWeight: FontWeight.w500,
                    letterSpacing: -.25,
                    height: 1.75,
                  ),
                  decoration: const InputDecoration(
                    hintText: 'Was möchtest du dir merken?',
                    hintStyle: TextStyle(color: Color(0xFF71656F)),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.fromLTRB(20, 20, 20, 16),
                  ),
                ),
              ),
            ),
          ),
        ),
        const Positioned(
          top: 0,
          right: 14,
          child: IgnorePointer(
            child: RecordArt(RecordIllustration.pencil, width: 78),
          ),
        ),
      ],
    );
  }
}

class _NotebookLines extends CustomPainter {
  const _NotebookLines(this.lineHeight);

  final double lineHeight;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0xFFE5DFD8);
    for (var y = 20 + lineHeight; y < size.height - 8; y += lineHeight) {
      canvas.drawLine(Offset(16, y), Offset(size.width - 16, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _NotebookLines oldDelegate) =>
      lineHeight != oldDelegate.lineHeight;
}
