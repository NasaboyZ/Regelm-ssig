import 'package:material_ui/material_ui.dart';
import 'package:rive/rive.dart' as rive;

import '../../models/tracking_catalog.dart';
import '../../viewmodels/record_view_model.dart';
import 'record_style.dart';

const _artboardSize = Size(403, 874);

const _sections = [
  ('blutung', 'Blutung'),
  ('symptome', 'Körperliche Symptome'),
  ('aktivitaet', 'Sexuelle Aktivität'),
  ('verhuetung', 'Verhütung'),
  ('tests', 'Tests'),
  ('stimmung', 'Stimmung'),
  ('messwerte', 'Temperatur & Gewicht'),
  ('termine', 'Termine'),
  ('notizen', 'Notizen'),
];

// Each list follows the corresponding tracking catalog groups and options.
const _choiceBindings = <List<String>>[
  [
    'schmierblutung',
    'leichteBlutung',
    'mittlereBlutung',
    'starkeBlutung',
    'kleineGerinnsel',
    'grosseGerinnsel',
    'wiederverwendbareBinde',
    'einwegBinde',
    'tampon',
    'menstruationstasse',
    'menstruationsscheibe',
    'menstruationsschwamm',
    'periodenunterwaesche',
    'slipeinlage',
  ],
  [
    'akne',
    'blaehungen',
    'kraempfe',
    'heisshunger',
    'ausfluss',
    'muedigkeit',
    'fieber',
    'kopfschmerzen',
    'juckreiz',
    'uebelkeit',
    'starkeSchmerzen',
    'bauchschmerzen',
    'empfindlicheBrust',
    'eisprung',
  ],
  [
    'stiGeschuetzt',
    'stiUngeschuetzt',
    'schwangerschaftGeschuetzt',
    'schwangerschaftUngeschuetzt',
    'masturbation',
    'oralsex',
    'orgasmus',
    'sexspielzeug',
    'analsex',
  ],
  [
    'pilleEingenommen',
    'pilleVergessen',
    'pilleDoppelt',
    'kondom',
    'diaphragma',
    'portiokappe',
    'verhuetungsschwamm',
    'spermizid',
    'coitusInterruptus',
    'notfallverhuetung',
    'spiraleNeu',
    'faedenKontrolliert',
    'spiraleEntfernt',
    'implantatNeu',
    'implantatEntfernt',
    'pflasterNeu',
    'pflasterEntfernt',
    'ringNeu',
    'ringEntfernt',
    'spritzeErhalten',
  ],
  [
    'stiPositiv',
    'stiNegativ',
    'schwangerschaftPositiv',
    'schwangerschaftNegativ',
  ],
  [
    'ruhig',
    'gestresst',
    'unmotiviert',
    'traurig',
    'gluecklich',
    'reizbar',
    'wuetend',
    'energiegeladen',
    'erregt',
  ],
];

const _moodPose = {
  'unmotivated': 1.0,
  'stressed': 2.0,
  'calm': 3.0,
  'happy': 4.0,
  'energetic': 5.0,
  'sad': 6.0,
  'irritable': 7.0,
  'angry': 8.0,
  'horny': 9.0,
};

/// The original artboards render the design and own their animation timelines.
/// Flutter owns the dated drafts and confirms persistence before updating checks.
class RecordRivePage extends StatefulWidget {
  const RecordRivePage({
    super.key,
    required this.file,
    required this.category,
    required this.viewModel,
    required this.onOpenCategory,
    required this.onBack,
    required this.onSave,
    required this.onEditForm,
    required this.fallback,
  });

  final rive.File file;
  final TrackingCategory? category;
  final RecordViewModel viewModel;
  final ValueChanged<TrackingCategory> onOpenCategory;
  final VoidCallback onBack;
  final VoidCallback onSave;
  final VoidCallback onEditForm;
  final Widget fallback;

  @override
  State<RecordRivePage> createState() => _RecordRivePageState();
}

class _RecordRivePageState extends State<RecordRivePage> {
  rive.RiveWidgetController? _controller;
  rive.ViewModelInstance? _bindings;
  final _options =
      <(TrackingGroup, TrackingOption, rive.ViewModelInstanceBoolean)>[];
  bool _pullScheduled = false;
  bool _pushing = false;
  final Map<String, bool> _lastPushed = {};
  final Map<String, double> _scaleStarts = {};

  int get _index =>
      trackingCategories.indexWhere((value) => value.id == widget.category?.id);
  RecordViewModel get vm => widget.viewModel;

  @override
  void initState() {
    super.initState();
    try {
      final page = _index;
      final controller = _controller = rive.RiveWidgetController(
        widget.file,
        artboardSelector: rive.ArtboardSelector.byName(
          page < 0 ? 'Tageserfassung' : _sections[page].$2,
        ),
      );
      final bindings = _bindings = controller.dataBind(rive.DataBind.auto());
      // Run the authored initialization before applying persisted app values.
      controller.advance(0);
      if (page >= 0 && page < _choiceBindings.length) {
        var i = 0;
        for (final group in widget.category!.groups) {
          for (final option in group.options) {
            final property = bindings.boolean(_choiceBindings[page][i++]);
            if (property == null) {
              throw StateError('Fehlende Rive-Auswahlbindung');
            }
            _options.add((group, option, property));
            property.addListener((_) => _schedulePull());
          }
        }
      }
      _syncFromFlutter();
    } catch (error) {
      debugPrint('Rive-Tageserfassung: $error');
      _disposeRive();
    }
  }

  @override
  void didUpdateWidget(covariant RecordRivePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncFromFlutter();
  }

  void _syncFromFlutter() {
    final bindings = _bindings;
    if (bindings == null) return;
    _pushing = true;
    try {
      final page = _index;
      _setString(
        bindings,
        'date',
        page < 0 ? '' : recordDateLabel(vm.selectedDay),
      );
      if (page < 0) {
        for (var i = 0; i < _sections.length; i++) {
          final flag = bindings.boolean('${_sections[i].$1}Erfasst');
          final saved = vm.hasSavedCategory(trackingCategories[i]);
          if (flag != null && flag.value != saved) flag.value = saved;
        }
      }
      if (page == 8) _setString(bindings, 'note', '');
      if (page == 5) {
        final mood = vm.entry.selections['mood']?.lastOrNull;
        _setNumber(bindings, 'mood', _moodPose[mood] ?? 0);
      }
      if (page == 6) {
        for (final (key, prefix, start, span) in [
          ('temperature', 'temp', 35.0, 4.0),
          ('weight', 'kg', 40.0, 80.0),
        ]) {
          final input = vm.measurementInput(key);
          _setString(bindings, key, input);
          final empty = bindings.boolean('${prefix}Empty');
          if (empty != null && empty.value != input.isEmpty) {
            empty.value = input.isEmpty;
          }
          final value = double.tryParse(input.replaceAll(',', '.'));
          final valid = value != null && value.isFinite;
          final currentStart = _scaleStarts[key] ?? start;
          final low = !valid
              ? start
              : value >= currentStart && value <= currentStart + span
              ? currentStart
              : _scaleStart(value, start, span);
          _scaleStarts[key] = low;
          final position = valid
              ? ((value - low) / span).clamp(0.0, 1.0) * 300
              : 150.0;
          for (var i = 0; i <= 4; i++) {
            _setString(
              bindings,
              '$prefix$i',
              (low + i * span / 4).toStringAsFixed(0),
            );
          }
          _setNumber(bindings, '${prefix}X', position);
          _setNumber(bindings, '${prefix}Fill', valid ? position : 0);
          _setNumber(bindings, '${prefix}Active', valid ? 1 : 0);
          _setNumber(bindings, '${prefix}Clear', input.isEmpty ? -320 : 130);
        }
      }
      if (page == 7) {
        final appointments = vm.entry.appointments;
        final appointment = appointments.firstOrNull;
        _setString(
          bindings,
          'counter',
          appointment == null
              ? 'Neuer Termin'
              : 'Termin 1 von ${appointments.length}',
        );
        _setString(bindings, 'title', appointment?.title ?? '');
        _setString(bindings, 'location', appointment?.location ?? '');
        _setString(
          bindings,
          'day',
          recordDateLabel(appointment?.startsAt ?? vm.selectedDay),
        );
        _setString(
          bindings,
          'time',
          appointment == null
              ? ''
              : recordTimeLabel(TimeOfDay.fromDateTime(appointment.startsAt)),
        );
        _setString(
          bindings,
          'alarm',
          recordAlarmLabel(appointment?.alarmMinutes),
        );
      }
      for (final (group, option, property) in _options) {
        final selected =
            vm.entry.selections[group.id]?.contains(option.code) ?? false;
        _lastPushed['${group.id}/${option.code}'] = selected;
        if (property.value != selected) property.value = selected;
      }
      _controller?.scheduleRepaint();
    } finally {
      _pushing = false;
    }
  }

  void _setString(rive.ViewModelInstance bindings, String key, String value) {
    final property = bindings.string(key);
    if (property != null && property.value != value) property.value = value;
  }

  void _setNumber(rive.ViewModelInstance bindings, String key, double value) {
    final property = bindings.number(key);
    if (property != null && property.value != value) property.value = value;
  }

  void _schedulePull() {
    if (_pushing || _pullScheduled) return;
    _pullScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _pullScheduled = false;
      if (mounted) _pullChoices();
    });
  }

  void _pullChoices() {
    if (!vm.canEdit) return;
    final changes = [
      for (final (group, option, property) in _options)
        if (property.value != _lastPushed['${group.id}/${option.code}'])
          (group, option, property.value),
    ];
    for (final (group, option, selected) in changes) {
      final previous =
          vm.entry.selections[group.id]?.contains(option.code) ?? false;
      if (selected != previous) vm.toggle(group, option.code);
    }
  }

  double _scaleStart(double value, double start, double span) {
    if (value >= start && value <= start + span) return start;
    final interval = span / 4;
    return ((value / interval).round() - 2) * interval;
  }

  void _changeMeasurement(String field, double value) =>
      vm.setMeasurement(field, _formatMeasurement(value));

  String _formatMeasurement(double value) =>
      value.toStringAsFixed(1).replaceAll('.', ',');

  Future<void> _editMeasurement(
    String field,
    String title,
    String initialValue,
  ) async {
    final text = await showDialog<String>(
      context: context,
      builder: (context) =>
          _MeasurementDialog(title: title, initialValue: initialValue),
    );
    if (!mounted || text == null || !vm.canEdit) return;
    vm.setMeasurement(field, text);
  }

  List<Widget> _measurementAreas(
    String field,
    String title,
    double centerY,
    double start,
    double span,
  ) {
    final raw = vm.measurementInput(field);
    final parsed = double.tryParse(raw.replaceAll(',', '.'));
    final value = parsed != null && parsed.isFinite ? parsed : start + span / 2;
    final low = _scaleStarts[field] ?? start;
    void slide(double x) {
      if (vm.canEdit) {
        _changeMeasurement(field, low + x.clamp(0, 300) * span / 300);
      }
    }

    return [
      _action(
        Rect.fromCenter(center: Offset(69, centerY), width: 48, height: 48),
        '$title verringern',
        () => _changeMeasurement(field, value - .1),
      ),
      _action(
        Rect.fromCenter(center: Offset(334, centerY), width: 48, height: 48),
        '$title erhöhen',
        () => _changeMeasurement(field, value + .1),
      ),
      _action(
        Rect.fromCenter(center: Offset(201, centerY), width: 140, height: 56),
        '$title eingeben',
        () => _editMeasurement(field, title, raw),
      ),
      if (raw.isNotEmpty)
        _action(
          Rect.fromLTWH(292, centerY - 86, 68, 40),
          '$title leeren',
          () => vm.setMeasurement(field, ''),
        ),
      Positioned(
        left: 51,
        top: centerY + 34,
        width: 300,
        height: 46,
        child: Semantics(
          slider: true,
          label: title,
          value: raw.isEmpty ? 'Kein Wert' : raw,
          increasedValue: _formatMeasurement(value + .1),
          decreasedValue: _formatMeasurement(value - .1),
          onIncrease: () => _changeMeasurement(field, value + .1),
          onDecrease: () => _changeMeasurement(field, value - .1),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (details) => slide(details.localPosition.dx),
            onHorizontalDragUpdate: (details) =>
                slide(details.localPosition.dx),
          ),
        ),
      ),
    ];
  }

  @override
  void dispose() {
    _disposeRive();
    super.dispose();
  }

  void _disposeRive() {
    _options.clear();
    _controller?.dispose();
    _controller = null;
    _bindings?.dispose();
    _bindings = null;
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    if (controller == null) return widget.fallback;
    final page = _index;
    return ColoredBox(
      color: RecordColors.paper,
      child: FittedBox(
        fit: BoxFit.contain,
        alignment: Alignment.topCenter,
        child: SizedBox.fromSize(
          size: _artboardSize,
          child: Stack(
            children: [
              Positioned.fill(
                child: rive.RiveWidget(
                  controller: controller,
                  fit: rive.Fit.fill,
                ),
              ),
              if (page < 0) ...[
                Positioned(
                  left: 24,
                  top: 54,
                  child: IconButton(
                    key: const ValueKey('record-overview-back'),
                    tooltip: 'Zurück',
                    onPressed: vm.isSaving ? null : widget.onBack,
                    style: IconButton.styleFrom(
                      backgroundColor: RecordColors.back,
                      foregroundColor: RecordColors.ink,
                      minimumSize: const Size.square(44),
                    ),
                    icon: const Icon(Icons.chevron_left),
                  ),
                ),
                Positioned(
                  left: 80,
                  top: 54,
                  height: 44,
                  child: Center(
                    child: Text(
                      recordDateLabel(vm.selectedDay),
                      style: recordDate,
                    ),
                  ),
                ),
                for (var i = 0; i < trackingCategories.length; i++)
                  _action(
                    Rect.fromLTWH(24, 177.0 + 71 * i, 354, 65),
                    trackingCategories[i].title,
                    () => widget.onOpenCategory(trackingCategories[i]),
                    key: ValueKey('category-${trackingCategories[i].id}'),
                    saved: vm.hasSavedCategory(trackingCategories[i]),
                  ),
              ] else ...[
                _action(const Rect.fromLTWH(24, 54, 45, 45), 'Zurück', () {
                  _pullChoices();
                  widget.onBack();
                }),
                _action(
                  const Rect.fromLTWH(24, 773, 354, 56),
                  'Eintrag speichern',
                  () {
                    _pullChoices();
                    widget.onSave();
                  },
                  key: const ValueKey('record-save'),
                ),
                if (page == 6) ...[
                  ..._measurementAreas('temperature', 'Temperatur', 318, 35, 4),
                  ..._measurementAreas('weight', 'Gewicht', 574, 40, 80),
                ],
                if (page == 7)
                  _action(
                    const Rect.fromLTWH(24, 168, 354, 573),
                    '${widget.category!.title} bearbeiten',
                    widget.onEditForm,
                  ),
                if (page == 8) ...[
                  // Cover the printed prompt so the editable field owns its hint.
                  const Positioned(
                    left: 46,
                    top: 239,
                    width: 245,
                    height: 27,
                    child: ColoredBox(color: Color(0xFFF7F4EE)),
                  ),
                  Positioned.fromRect(
                    rect: const Rect.fromLTWH(24, 203, 354, 536),
                    child: TextFormField(
                      key: ValueKey(vm.selectedDay),
                      initialValue: vm.entry.note,
                      onChanged: vm.setNote,
                      expands: true,
                      minLines: null,
                      maxLines: null,
                      textAlignVertical: TextAlignVertical.top,
                      textCapitalization: TextCapitalization.sentences,
                      style: const TextStyle(
                        color: RecordColors.ink,
                        fontFamily: 'Record Inter',
                        fontSize: 17,
                        height: 36 / 17,
                      ),
                      decoration: const InputDecoration(
                        border: InputBorder.none,
                        filled: false,
                        hintText: 'Was möchtest du dir merken?',
                        hintStyle: TextStyle(color: Color(0xFF71656F)),
                        contentPadding: EdgeInsets.fromLTRB(24, 37, 24, 16),
                      ),
                    ),
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _action(
    Rect bounds,
    String label,
    VoidCallback action, {
    Key? key,
    bool saved = false,
  }) => Positioned.fromRect(
    rect: bounds,
    child: Semantics(
      key: key,
      button: true,
      label: saved ? '$label, gespeichert' : label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: vm.canEdit ? action : null,
      ),
    ),
  );
}

class _MeasurementDialog extends StatefulWidget {
  const _MeasurementDialog({required this.title, required this.initialValue});

  final String title;
  final String initialValue;

  @override
  State<_MeasurementDialog> createState() => _MeasurementDialogState();
}

class _MeasurementDialogState extends State<_MeasurementDialog> {
  late final _controller = TextEditingController(text: widget.initialValue);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: RecordColors.paper,
      title: Text(widget.title, style: recordSection),
      content: TextField(
        controller: _controller,
        autofocus: true,
        keyboardType: const TextInputType.numberWithOptions(
          decimal: true,
          signed: true,
        ),
        style: recordLabel,
        onSubmitted: (_) => Navigator.pop(context, _controller.text),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Abbrechen'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _controller.text),
          child: const Text('Übernehmen'),
        ),
      ],
    );
  }
}
