import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../theme/tracking_design.dart';
import 'record_style.dart';

class RecordSavedView extends StatefulWidget {
  const RecordSavedView({super.key, required this.date});

  static const displayDuration = Duration(milliseconds: 1500);

  final DateTime date;

  @override
  State<RecordSavedView> createState() => _RecordSavedViewState();
}

class _RecordSavedViewState extends State<RecordSavedView> {
  late final Timer _dismissTimer;

  @override
  void initState() {
    super.initState();
    _dismissTimer = Timer(RecordSavedView.displayDuration, () {
      if (mounted && ModalRoute.of(context)?.isCurrent == true) {
        Navigator.of(context).pop();
      }
    });
  }

  @override
  void dispose() {
    _dismissTimer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final date = recordDateLabel(widget.date);
    return Scaffold(
      backgroundColor: TrackingColors.paper,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Semantics(
              liveRegion: true,
              label: 'Eintrag gespeichert, $date',
              excludeSemantics: true,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CircleAvatar(
                    radius: 44,
                    backgroundColor: TrackingColors.lavender,
                    foregroundColor: TrackingColors.violet,
                    child: Icon(Icons.check, size: 48),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Eintrag gespeichert',
                    textAlign: TextAlign.center,
                    style: TrackingType.title(34),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    date,
                    textAlign: TextAlign.center,
                    style: TrackingType.body(
                      16,
                      color: TrackingColors.clayText,
                      weight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
