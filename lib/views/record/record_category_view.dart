import 'package:material_ui/material_ui.dart';

import '../../models/tracking_catalog.dart';
import '../../viewmodels/record_view_model.dart';
import 'record_illustration.dart';
import 'record_style.dart';

part 'record_measurement.dart';
part 'record_notes.dart';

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
