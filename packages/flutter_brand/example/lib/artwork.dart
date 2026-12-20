import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pickforge_brand/pickforge_brand.dart';

import 'samples.dart';

enum ArtworkKind { portrait, statue, lasca }

class _Bust {
  _Bust(this.bytes, this.width, this.height);
  final Uint8List bytes;
  final int width, height;
  late final surface = ForgeStatueSurface.fromGrayscale(
    pixels: bytes,
    srcWidth: width,
    srcHeight: height,
    targetWidth: 144,
    targetHeight: 144,
  );

  static Future<_Bust> load(String name) async {
    final data = await rootBundle.load('assets/$name.jpg');
    final codec = await ui.instantiateImageCodec(Uint8List.sublistView(data));
    try {
      final image = (await codec.getNextFrame()).image;
      try {
        final rgba = (await image.toByteData())!;
        final bytes = Uint8List(image.width * image.height);
        for (var i = 0; i < bytes.length; i++) {
          bytes[i] = rgba.getUint8(4 * i);
        }
        return _Bust(bytes, image.width, image.height);
      } finally {
        image.dispose();
      }
    } finally {
      codec.dispose();
    }
  }
}

class Artwork extends StatefulWidget {
  const Artwork(this.kind, {super.key});
  final ArtworkKind kind;
  @override
  State<Artwork> createState() => _ArtworkState();
}

class _ArtworkState extends State<Artwork> {
  ForgeBustState pose = ForgeBustState.idle;
  bool active = true;
  bool small = false;
  late final busts = Future.wait([
    _Bust.load('bust-caliope'),
    _Bust.load('bust-caliope-falando'),
  ]);

  Widget render(BuildContext context, AsyncSnapshot<List<_Bust>> snapshot) {
    if (snapshot.hasError) return const Text('Could not load Calliope');
    if (!snapshot.hasData) return const SizedBox.square(dimension: 144);
    final bust = snapshot.requireData.first;
    final speaking = snapshot.requireData.last;
    if (widget.kind == ArtworkKind.portrait) {
      return ForgePortrait(
        bytes: pose == ForgeBustState.writing ? speaking.bytes : bust.bytes,
        width: bust.width,
        size: 120,
        state: pose,
        active: active,
        label: 'Calliope',
      );
    }
    return ForgeLivingStatue(
      surface: bust.surface,
      speakingSurface: speaking.surface,
      size: const Size.square(144),
      state: pose,
      enabled: active,
      label: 'Calliope',
      hasAttentionCue: pose == ForgeBustState.needsYou,
    );
  }

  @override
  Widget build(BuildContext context) => sample(
    widget.kind == ArtworkKind.lasca
        ? ForgeLasca(
            size: small ? 48 : 104,
            state: pose,
            active: active,
            label: 'Lasca',
          )
        : FutureBuilder(future: busts, builder: render),
    [
      choices(
        ['Idle', 'Thinking', 'Writing', 'Needs you', 'Error', 'Sleeping'],
        pose.index,
        (i) => setState(() => pose = ForgeBustState.values[i]),
      ),
      choices(
        ['Active', 'Paused'],
        active ? 0 : 1,
        (i) => setState(() => active = i == 0),
      ),
      if (widget.kind == ArtworkKind.lasca)
        choices(
          ['Large', 'Small'],
          small ? 1 : 0,
          (i) => setState(() => small = i == 1),
        ),
    ],
  );
}
