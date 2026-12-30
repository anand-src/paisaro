import 'dart:typed_data';
import 'dart:ui' as ui;

Future<Uint8List> pngThumbnail(Uint8List bytes, int side) async {
  if (bytes.length > 8 * 1024 * 1024) throw const FormatException();
  final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
  ui.ImageDescriptor? descriptor;
  ui.Codec? codec;
  ui.Image? image;
  try {
    descriptor = await ui.ImageDescriptor.encoded(buffer);
    final scale = descriptor.width > descriptor.height
        ? descriptor.width
        : descriptor.height;
    if (scale > 20000) throw const FormatException();
    codec = await descriptor.instantiateCodec(
      targetWidth: scale > side
          ? (descriptor.width * side ~/ scale).clamp(1, side)
          : descriptor.width,
      targetHeight: scale > side
          ? (descriptor.height * side ~/ scale).clamp(1, side)
          : descriptor.height,
    );
    image = (await codec.getNextFrame()).image;
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    if (png == null) throw const FormatException();
    return png.buffer.asUint8List();
  } finally {
    image?.dispose();
    codec?.dispose();
    descriptor?.dispose();
    buffer.dispose();
  }
}
