import 'package:rive/rive.dart' as rive;

Future<rive.File?> loadRiveAppArtboards(String asset) async {
  if (!await rive.RiveNative.init()) return null;
  return rive.File.asset(asset, riveFactory: rive.Factory.rive);
}
