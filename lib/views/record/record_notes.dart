part of 'record_category_view.dart';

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
