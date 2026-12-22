import 'package:material_ui/material_ui.dart';
import 'package:rive/rive.dart' as rive;

import '../../models/day_entry.dart';
import '../../models/tracking_catalog.dart';
import '../../viewmodels/record_view_model.dart';
import 'record_appointment_form.dart';
import 'record_category_view.dart';
import 'record_illustration.dart';
import 'record_rive_page.dart';
import 'record_style.dart';

const _weekdays = ['Mo', 'Di', 'Mi', 'Do', 'Fr', 'Sa', 'So'];

class RecordView extends StatefulWidget {
  const RecordView({super.key, required this.viewModel, this.animate = false});

  final RecordViewModel viewModel;
  final bool animate;

  @override
  State<RecordView> createState() => _RecordViewState();
}

class _RecordViewState extends State<RecordView> {
  RecordViewModel get vm => widget.viewModel;
  TrackingCategory? _selectedCategory;
  bool _showDays = false;
  bool _leaving = false;
  bool _editingForm = false;
  rive.File? _riveFile;
  DayAppointment? _editingAppointment;
  var _appointmentForm = GlobalKey<RecordAppointmentFormState>();

  @override
  void initState() {
    super.initState();
    vm.load();
    if (widget.animate) _loadRive();
  }

  Future<void> _loadRive() async {
    try {
      if (!await rive.RiveNative.init()) return;
      final file = await rive.File.asset(
        'assets/rive/daily_record.riv',
        riveFactory: rive.Factory.rive,
      );
      if (!mounted) {
        file?.dispose();
        return;
      }
      setState(() => _riveFile = file);
    } catch (error) {
      debugPrint('Rive-Tageserfassung konnte nicht geladen werden: $error');
    }
  }

  @override
  void dispose() {
    _riveFile?.dispose();
    super.dispose();
  }

  void _resetAppointment([DayAppointment? appointment]) {
    _editingAppointment = appointment;
    _appointmentForm = GlobalKey<RecordAppointmentFormState>();
  }

  Future<void> _save() async {
    final appointmentForm = _appointmentForm.currentState;
    if (appointmentForm != null &&
        appointmentForm.hasPendingChanges &&
        !appointmentForm.submit()) {
      return;
    }
    FocusScope.of(context).unfocus();
    if (await vm.save() && mounted) {
      setState(() {
        _selectedCategory = null;
        _editingForm = false;
        _resetAppointment();
      });
      if (vm.reminderWarning case final message?) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(message)));
      }
    } else if (mounted &&
        ['temperature', 'weight'].any(
          (field) =>
              vm.measurementError(field, vm.measurementInput(field)) != null,
        )) {
      setState(() {
        _editingForm = true;
        _selectedCategory = trackingCategories.firstWhere(
          (category) => category.id == 'measurements',
        );
      });
    }
  }

  Future<bool> _confirmDiscardAppointment() async {
    if (_appointmentForm.currentState?.hasPendingChanges != true) return true;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Terminentwurf verwerfen?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Weiter bearbeiten'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Verwerfen'),
          ),
        ],
      ),
    );
    return confirmed == true;
  }

  Future<void> _back() async {
    if (vm.isSaving || _leaving) return;
    if (_selectedCategory != null) {
      if (await _confirmDiscardAppointment() && mounted) {
        FocusScope.of(context).unfocus();
        setState(() {
          _resetAppointment();
          _selectedCategory = null;
          _editingForm = false;
        });
      }
      return;
    }
    if (!vm.isDirty) {
      Navigator.pop(context);
      return;
    }
    final action = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Änderungen speichern?'),
        content: const Text(
          'Deine Eingaben für alle bearbeiteten Tage sind noch nicht gespeichert.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Weiter erfassen'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, 'discard'),
            child: const Text('Verwerfen'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, 'save'),
            child: const Text('Speichern'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (action == 'save') await _save();
    if (action == 'discard') {
      setState(() => _leaving = true);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.pop(context);
      });
    }
  }

  Future<void> _selectDay(DateTime date) async {
    if (date == vm.selectedDay) return;
    if (!await _confirmDiscardAppointment() || !mounted) return;
    FocusScope.of(context).unfocus();
    setState(_resetAppointment);
    vm.selectDay(date);
  }

  Future<void> _pickDay() async {
    final date = await showDatePicker(
      context: context,
      initialDate: vm.selectedDay,
      firstDate: DateTime(1900),
      lastDate: DateTime(2200),
      helpText: 'Tag erfassen',
      cancelText: 'Abbrechen',
      confirmText: 'Auswählen',
    );
    if (date != null && mounted) await _selectDay(date);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: vm,
    builder: (context, _) => PopScope(
      canPop:
          _leaving ||
          (_selectedCategory == null && !vm.isDirty && !vm.isSaving),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(backgroundColor: RecordColors.paper, body: _content()),
    ),
  );

  Widget _content() {
    final fallback = SafeArea(
      bottom: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: switch (vm.state) {
            RecordLoading() => const Center(child: CircularProgressIndicator()),
            RecordError(:final message) => Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _header(null),
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(message, textAlign: TextAlign.center),
                ),
                FilledButton(
                  onPressed: vm.load,
                  child: const Text('Erneut versuchen'),
                ),
              ],
            ),
            RecordReady() || RecordSaving() => _body(),
          },
        ),
      ),
    );
    final file = _riveFile;
    final category = _selectedCategory;
    final media = MediaQuery.of(context);
    if (file == null ||
        _editingForm ||
        _showDays ||
        (vm.state is! RecordReady && !vm.isSaving) ||
        vm.saveError != null ||
        media.accessibleNavigation ||
        media.textScaler.scale(16) > 19 ||
        (category == null
            ? vm.customCategories.isNotEmpty
            : vm.customCategories.containsKey(category.id) ||
                  (vm.entry.customValues[category.id]?.isNotEmpty ?? false))) {
      return fallback;
    }
    return AbsorbPointer(
      absorbing: vm.isSaving,
      child: RecordRivePage(
        key: ValueKey(category?.id ?? 'overview'),
        file: file,
        category: category,
        viewModel: vm,
        onOpenCategory: (category) =>
            setState(() => _selectedCategory = category),
        onChooseDate: _pickDay,
        onBack: _back,
        onSave: _save,
        onEditForm: () => setState(() => _editingForm = true),
        fallback: fallback,
      ),
    );
  }

  Widget _body() {
    final category = _selectedCategory;
    return Column(
      children: [
        _header(category),
        if (_showDays) ...[
          _DayStrip(viewModel: vm, onSelectDay: _selectDay),
          TextButton(
            onPressed: vm.canEdit ? _pickDay : null,
            child: const Text('Datum wählen'),
          ),
        ],
        Expanded(
          child: AbsorbPointer(
            absorbing: vm.isSaving,
            child: SingleChildScrollView(
              key: ValueKey(
                category == null
                    ? 'record-scroll'
                    : 'record-detail-${category.id}',
              ),
              padding: const EdgeInsets.fromLTRB(24, 4, 24, 16),
              child: category == null
                  ? _overview()
                  : RecordCategoryView(
                      key: ValueKey('${category.id}-${dayKey(vm.selectedDay)}'),
                      category: category,
                      viewModel: vm,
                      appointments: category.id == 'appointments'
                          ? _appointments()
                          : const SizedBox.shrink(),
                    ),
            ),
          ),
        ),
        if (category != null || vm.isDirty) _footer(),
      ],
    );
  }

  Widget _header(TrackingCategory? category) {
    final date = vm.selectedDay;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                tooltip: 'Zurück',
                onPressed: vm.isSaving ? null : _back,
                style: IconButton.styleFrom(backgroundColor: RecordColors.back),
                icon: const Icon(Icons.chevron_left, color: RecordColors.ink),
              ),
              Expanded(
                child: Align(
                  alignment: category == null
                      ? Alignment.centerLeft
                      : Alignment.center,
                  child: TextButton(
                    key: const ValueKey('record-date'),
                    onPressed: vm.canEdit
                        ? () => setState(() => _showDays = !_showDays)
                        : null,
                    style: TextButton.styleFrom(
                      foregroundColor: RecordColors.clay,
                    ),
                    child: Text(
                      recordDateLabel(date),
                      textAlign: TextAlign.center,
                      style: recordDate,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 48),
            ],
          ),
          if (category == null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Tageserfassung',
                      style: recordHeading.copyWith(
                        fontSize: 34,
                        letterSpacing: -1.2,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  const RecordArt(RecordIllustration.wavingMascot, width: 84),
                ],
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 12, 8, 8),
              child: Text(
                category.id == 'mood'
                    ? 'Wie fühlst du\ndich gerade?'
                    : category.title,
                textAlign: TextAlign.center,
                style: switch (category.id) {
                  'mood' => recordHeading.copyWith(
                    fontSize: 37,
                    letterSpacing: -1.2,
                    height: 38 / 37,
                  ),
                  'measurements' => recordHeading.copyWith(
                    fontSize: 30,
                    letterSpacing: -.96,
                  ),
                  'symptoms' => recordHeading.copyWith(fontSize: 31),
                  'notes' ||
                  'appointments' => recordHeading.copyWith(letterSpacing: -.96),
                  'sexual' ||
                  'contraception' ||
                  'tests' => recordHeading.copyWith(letterSpacing: -.8),
                  _ => recordHeading,
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _overview() => Column(
    children: [
      for (final category in trackingCategories) _categoryRow(category),
      for (final category in vm.customCategories.entries)
        _categoryRow(TrackingCategory(category.key, category.value, const [])),
    ],
  );

  Widget _categoryRow(TrackingCategory category) {
    final saved = vm.hasSavedCategory(category);
    final (icon, foreground, background) = switch (category.id) {
      'bleeding' => (
        Icons.water_drop_outlined,
        RecordColors.clayIcon,
        RecordColors.peach,
      ),
      'symptoms' => (
        Icons.monitor_heart_outlined,
        RecordColors.mintIcon,
        RecordColors.mint,
      ),
      'sexual' => (
        Icons.link,
        RecordColors.lavenderIcon,
        RecordColors.lavender,
      ),
      'contraception' => (
        Icons.verified_user_outlined,
        RecordColors.mintIcon,
        RecordColors.mint,
      ),
      'tests' => (
        Icons.science_outlined,
        RecordColors.sandIcon,
        RecordColors.sand,
      ),
      'mood' => (
        Icons.sentiment_satisfied_alt,
        RecordColors.lavenderIcon,
        RecordColors.lavender,
      ),
      'measurements' => (
        Icons.thermostat,
        RecordColors.clayIcon,
        RecordColors.peach,
      ),
      'appointments' => (
        Icons.calendar_today_outlined,
        RecordColors.mintIcon,
        RecordColors.mint,
      ),
      _ => (
        Icons.description_outlined,
        RecordColors.sandIcon,
        RecordColors.sand,
      ),
    };
    return Column(
      children: [
        ListTile(
          key: ValueKey('category-${category.id}'),
          minTileHeight: 70,
          contentPadding: EdgeInsets.zero,
          horizontalTitleGap: 18,
          leading: CircleAvatar(
            radius: 22,
            backgroundColor: background,
            foregroundColor: foreground,
            child: Icon(icon, size: 22),
          ),
          title: Text(category.title, style: recordCategoryLabel),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (saved)
                Icon(
                  Icons.check,
                  key: ValueKey('category-saved-${category.id}'),
                  semanticLabel: 'Gespeichert',
                  color: RecordColors.saved,
                  size: 20,
                ),
              const SizedBox(width: 8),
              const Icon(
                Icons.chevron_right,
                color: RecordColors.chevron,
                size: 20,
              ),
            ],
          ),
          onTap: vm.canEdit
              ? () => setState(() => _selectedCategory = category)
              : null,
        ),
        const Divider(
          height: 1,
          thickness: 1,
          indent: 56,
          color: RecordColors.line,
        ),
      ],
    );
  }

  Widget _appointments() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: const Color(0xFFECE6F2),
          foregroundColor: const Color(0xFF5D4A72),
          textStyle: recordLabel.copyWith(fontSize: 16, letterSpacing: -.28),
          minimumSize: const Size(0, 64),
        ),
        onPressed: () async {
          if (await _confirmDiscardAppointment() && mounted) {
            setState(_resetAppointment);
          }
        },
        child: const Text('Neuer Termin'),
      ),
      for (final appointment in vm.entry.appointments)
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(appointment.title),
          subtitle: Text(
            '${recordTimeLabel(TimeOfDay.fromDateTime(appointment.startsAt))}'
            '${appointment.location.isEmpty ? '' : ' · ${appointment.location}'}'
            '${appointment.alarmMinutes == null ? '' : '\nAlarm: ${appointment.alarmMinutes == 0 ? 'zum Termin' : '${appointment.alarmMinutes} Min. vorher'}'}',
          ),
          trailing: const Icon(Icons.chevron_right),
          onTap: () async {
            if (await _confirmDiscardAppointment() && mounted) {
              setState(() => _resetAppointment(appointment));
            }
          },
        ),
      const SizedBox(height: 22),
      RecordAppointmentForm(
        key: _appointmentForm,
        date: vm.selectedDay,
        appointment: _editingAppointment,
        onSubmit: (appointment) {
          setState(_resetAppointment);
          vm.putAppointment(appointment);
        },
        onRemove: () {
          final appointment = _editingAppointment;
          if (appointment == null) return;
          setState(_resetAppointment);
          vm.removeAppointment(appointment.id);
        },
      ),
    ],
  );

  Widget _footer() => SafeArea(
    top: false,
    minimum: const EdgeInsets.fromLTRB(24, 8, 24, 16),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (vm.saveError case final error?)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              error,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        FilledButton(
          key: const ValueKey('record-save'),
          onPressed: vm.isSaving ? null : _save,
          style: FilledButton.styleFrom(
            backgroundColor: RecordColors.button,
            foregroundColor: RecordColors.buttonText,
            minimumSize: const Size(0, 56),
            textStyle: recordButton,
            shape: const StadiumBorder(),
          ),
          child: Text(vm.isSaving ? 'Wird gespeichert …' : 'Eintrag speichern'),
        ),
      ],
    ),
  );
}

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
