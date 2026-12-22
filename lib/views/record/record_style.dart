import 'package:material_ui/material_ui.dart';

import '../../widgets/cycle/cycle_calendar.dart' show monthNames;

abstract final class RecordColors {
  static const paper = Color(0xFFFDFBF7);
  static const ink = Color(0xFF231710);
  static const button = Color(0xFF231B1A);
  static const buttonText = Color(0xFFFFFEFB);
  static const optionText = Color(0xFF291F2D);
  static const secondaryOptionText = Color(0xFF433945);
  static const muted = Color(0xFF71675E);
  static const clay = Color(0xFF9E4B25);
  static const peach = Color(0xFFFAE7DD);
  static const mint = Color(0xFFE2EEE7);
  static const lavender = Color(0xFFECE7F3);
  static const sand = Color(0xFFF6EAD9);
  static const control = Color(0xFFF1EEE9);
  static const back = Color(0xFFF3EFE9);
  static const line = Color(0xFFE6E0D9);
  static const outline = Color(0xFFDAD4CD);
  static const selection = Color(0xFFDAD0E8);
  static const selectionOutline = Color(0xFF675579);
  static const saved = Color(0xFF6D5685);
  static const chevron = Color(0xFF958980);
  static const clayIcon = Color(0xFFAB4928);
  static const mintIcon = Color(0xFF44665E);
  static const lavenderIcon = Color(0xFF655178);
  static const sandIcon = Color(0xFF92522C);
}

const recordHeading = TextStyle(
  fontFamily: 'Bricolage Grotesque',
  color: RecordColors.ink,
  fontSize: 32,
  fontWeight: FontWeight.w600,
  letterSpacing: -1,
);

const recordDate = TextStyle(
  fontFamily: 'Record Inter',
  color: RecordColors.clay,
  fontSize: 15,
  fontWeight: FontWeight.w600,
  letterSpacing: -.25,
);

const recordCategoryLabel = TextStyle(
  fontFamily: 'Record Inter',
  color: RecordColors.ink,
  fontSize: 17,
  fontWeight: FontWeight.w600,
  letterSpacing: -.35,
);

const recordLabel = TextStyle(
  fontFamily: 'Record Inter',
  color: RecordColors.ink,
  fontSize: 16,
  fontWeight: FontWeight.w600,
  letterSpacing: -.25,
);

const recordSection = TextStyle(
  fontFamily: 'Bricolage Grotesque',
  color: RecordColors.ink,
  fontSize: 21,
  fontWeight: FontWeight.w600,
  letterSpacing: -.45,
);

const recordHint = TextStyle(
  fontFamily: 'Record Inter',
  color: RecordColors.muted,
  fontSize: 13,
  fontWeight: FontWeight.w500,
  letterSpacing: -.15,
);

const recordButton = TextStyle(
  fontFamily: 'Record Inter',
  fontSize: 16.5,
  fontWeight: FontWeight.w600,
  letterSpacing: -.35,
);

String recordDateLabel(DateTime date) =>
    '${date.day}. ${monthNames[date.month - 1]} ${date.year}';

String recordTimeLabel(TimeOfDay time) =>
    '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';

const recordAlarmLabels = <int?, String>{
  null: 'Kein Alarm',
  0: 'Zum Termin',
  5: '5 Minuten vorher',
  15: '15 Minuten vorher',
  30: '30 Minuten vorher',
  60: '1 Stunde vorher',
  1440: '1 Tag vorher',
};

String recordAlarmLabel(int? minutes) =>
    recordAlarmLabels[minutes] ?? '$minutes Minuten vorher';
