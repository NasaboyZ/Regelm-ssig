import 'package:material_ui/material_ui.dart';

import '../../models/day_entry.dart';
import 'record_style.dart';

class RecordAppointmentForm extends StatefulWidget {
  const RecordAppointmentForm({
    super.key,
    required this.date,
    required this.appointment,
    required this.onSubmit,
    required this.onRemove,
  });

  final DateTime date;
  final DayAppointment? appointment;
  final ValueChanged<DayAppointment> onSubmit;
  final VoidCallback onRemove;

  @override
  State<RecordAppointmentForm> createState() => RecordAppointmentFormState();
}

class RecordAppointmentFormState extends State<RecordAppointmentForm> {
  final _form = GlobalKey<FormState>();
  late String _title = widget.appointment?.title ?? '';
  late String _location = widget.appointment?.location ?? '';
  late DateTime _date = localDay(widget.appointment?.startsAt ?? widget.date);
  late TimeOfDay _time = widget.appointment == null
      ? const TimeOfDay(hour: 9, minute: 0)
      : TimeOfDay.fromDateTime(widget.appointment!.startsAt);
  late int? _alarm = widget.appointment?.alarmMinutes;
  String? _error;

  bool get hasPendingChanges =>
      _title.trim() != (widget.appointment?.title ?? '') ||
      _location.trim() != (widget.appointment?.location ?? '') ||
      _date != localDay(widget.appointment?.startsAt ?? widget.date) ||
      _time !=
          (widget.appointment == null
              ? const TimeOfDay(hour: 9, minute: 0)
              : TimeOfDay.fromDateTime(widget.appointment!.startsAt)) ||
      _alarm != widget.appointment?.alarmMinutes;

  Future<void> _chooseDay() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(1900),
      lastDate: DateTime(2200),
      helpText: 'Tag wählen',
      cancelText: 'Abbrechen',
      confirmText: 'Übernehmen',
    );
    if (date != null && mounted) setState(() => _date = date);
  }

  Future<void> _chooseTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: _time,
      helpText: 'Zeit wählen',
      cancelText: 'Abbrechen',
      confirmText: 'Übernehmen',
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (time != null && mounted) setState(() => _time = time);
  }

  Future<void> _chooseAlarm() async {
    final alarm = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: RecordColors.paper,
      useSafeArea: true,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const ListTile(title: Text('Alarm', style: recordLabel)),
              for (final entry in recordAlarmLabels.entries)
                ListTile(
                  title: Text(entry.value),
                  trailing: entry.key == _alarm
                      ? const Icon(Icons.check)
                      : null,
                  onTap: () => Navigator.pop(context, entry.key ?? -1),
                ),
            ],
          ),
        ),
      ),
    );
    if (alarm != null && mounted) {
      setState(() {
        _alarm = alarm < 0 ? null : alarm;
        _error = null;
      });
    }
  }

  bool submit() {
    if (!_form.currentState!.validate()) return false;
    final startsAt = DateTime(
      _date.year,
      _date.month,
      _date.day,
      _time.hour,
      _time.minute,
    );
    if (_alarm != null &&
        !startsAt
            .subtract(Duration(minutes: _alarm!))
            .isAfter(DateTime.now())) {
      setState(() {
        _error =
            'Die Alarmzeit liegt in der Vergangenheit. Bitte ändere die Zeit oder wähle „Kein Alarm“.';
      });
      return false;
    }
    widget.onSubmit(
      DayAppointment(
        id:
            widget.appointment?.id ??
            DateTime.now().microsecondsSinceEpoch.toString(),
        title: _title.trim(),
        location: _location.trim(),
        startsAt: startsAt,
        alarmMinutes: _alarm,
      ),
    );
    return true;
  }

  @override
  Widget build(BuildContext context) => Form(
    key: _form,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _field(
          field: 'title',
          label: 'Titel',
          hint: 'Pflichtfeld',
          initialValue: _title,
          onChanged: (value) => _title = value,
          validator: (value) => value == null || value.trim().isEmpty
              ? 'Bitte gib einen Titel ein.'
              : null,
        ),
        const SizedBox(height: 12),
        _field(
          field: 'location',
          label: 'Ort',
          hint: 'Optional',
          initialValue: _location,
          onChanged: (value) => _location = value,
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 2,
              child: _picker('Tag', recordDateLabel(_date), _chooseDay),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _picker('Zeit', recordTimeLabel(_time), _chooseTime),
            ),
          ],
        ),
        const SizedBox(height: 14),
        _picker(
          'Alarm',
          recordAlarmLabel(_alarm),
          _chooseAlarm,
          icon: Icons.expand_more,
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFECE6F2),
                foregroundColor: const Color(0xFF524360),
                textStyle: recordLabel.copyWith(
                  fontSize: 15,
                  letterSpacing: -.3,
                ),
                minimumSize: const Size(0, 48),
              ),
              onPressed: submit,
              icon: Icon(widget.appointment == null ? Icons.add : Icons.check),
              label: Text(
                widget.appointment == null
                    ? 'Termin hinzufügen'
                    : 'Termin übernehmen',
              ),
            ),
            if (widget.appointment != null)
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: RecordColors.clay,
                  textStyle: recordLabel.copyWith(
                    fontSize: 15,
                    letterSpacing: -.3,
                  ),
                  side: const BorderSide(color: Color(0xFFDAD4CD)),
                  minimumSize: const Size(0, 48),
                ),
                onPressed: widget.onRemove,
                child: const Text('Entfernen'),
              ),
          ],
        ),
      ],
    ),
  );

  Widget _field({
    required String field,
    required String label,
    required String hint,
    required String initialValue,
    required ValueChanged<String> onChanged,
    FormFieldValidator<String>? validator,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(child: Text(label, style: recordLabel)),
            Flexible(
              child: Text(
                hint,
                style: recordHint.copyWith(
                  color: const Color(0xFF756862),
                  letterSpacing: -.2,
                ),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 8),
      Semantics(
        label: label,
        child: TextFormField(
          key: ValueKey('appointment-$field'),
          initialValue: initialValue,
          style: recordHint.copyWith(fontSize: 17, color: RecordColors.ink),
          textCapitalization: TextCapitalization.sentences,
          onChanged: onChanged,
          validator: validator,
          decoration: InputDecoration(
            filled: true,
            fillColor: RecordColors.control,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(18),
              borderSide: BorderSide.none,
            ),
          ),
        ),
      ),
    ],
  );

  Widget _picker(
    String label,
    String value,
    VoidCallback onTap, {
    IconData? icon,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(label, style: recordLabel),
      const SizedBox(height: 5),
      TextButton(
        style: TextButton.styleFrom(
          backgroundColor: RecordColors.control,
          foregroundColor: RecordColors.ink,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        onPressed: onTap,
        child: Row(
          children: [
            Expanded(
              child: Text(
                value,
                style: recordHint.copyWith(
                  color: RecordColors.ink,
                  fontSize: label == 'Alarm' ? 17 : 15,
                  letterSpacing: label == 'Tag' ? -.34 : -.25,
                ),
              ),
            ),
            if (icon != null) Icon(icon, size: 18),
          ],
        ),
      ),
    ],
  );
}
