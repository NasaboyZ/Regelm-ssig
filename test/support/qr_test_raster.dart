import 'package:regelmaessig/models/mlqr_code.dart';

MlqrRgbRaster enlarge(
  MlqrRgbRaster raster, {
  int scale = 6,
  bool tint = false,
}) {
  final width = (raster.width + 8) * scale;
  final height = (raster.height + 8) * scale;
  return MlqrRgbRaster(
    width: width,
    height: height,
    pixels: [
      for (var row = 0; row < height; row++)
        for (var col = 0; col < width; col++)
          (() {
            final x = col ~/ scale - 4;
            final y = row ~/ scale - 4;
            final rgb =
                x < 0 || y < 0 || x >= raster.width || y >= raster.height
                ? 0xffffff
                : raster.pixelAt(y, x);
            if (!tint) return rgb;
            return ((((rgb >> 16) & 255) * 0.7 + 20).round() << 16) |
                ((((rgb >> 8) & 255) * 0.8 + 15).round() << 8) |
                ((rgb & 255) * 0.65 + 25).round();
          })(),
    ],
  );
}
