part of '../fennec.dart';

extension _Pigment on _Drawing {
  // A tilted stack of planes. Project the rim at two depths, with a brief
  // quarter-turn on each takeoff. The detailed drawing stays on the front.
  double get yaw =>
      .40 * bump(.245, .093) -
      .48 * bump(.605, .105) +
      .16 * bump(.78, .069) +
      .11 * thought * sin(1);
  double get pitch => .27 * bump(.36, .1) - .19 * bump(.72, .09);
  double get impact => const [
    .54,
    .38,
    .33,
    .54,
    .34,
    .35,
    .57,
    .31,
    .5,
    .44,
    .53,
    .29,
    .62,
  ][id];
  Color get edge => Color.lerp(coat, const Color(0xff242044), .62)!;
  Color get flare => const [
    Color(0xffffdf92),
    Color(0xffb4fbff),
    Color(0xff92ffed),
    Color(0xffff94dc),
    Color(0xffeaff91),
    Color(0xffc9bcff),
    Color(0xfffff3c0),
    Color(0xfff8fe95),
    Color(0xff819aff),
    Color(0xffffb892),
    Color(0xffff9780),
    Color(0xff93ebff),
    Color(0xff86dff6),
  ][id];

  void illustrated(void Function() paintFace) {
    const area = Rect.fromLTRB(-165, -150, 165, 150);
    c.save();
    c.transform(
      (Matrix4.identity()
            ..setEntry(3, 0, yaw * .0026)
            ..setEntry(3, 1, pitch * .002)
            ..setEntry(0, 0, m.cos(yaw))
            ..setEntry(1, 1, m.cos(pitch)))
          .storage,
    );
    // Reuse the same vector drawing for the bevel and the lit face.
    final recorder = PictureRecorder();
    final screen = c;
    c = Canvas(recorder);
    paintFace();
    final art = recorder.endRecording();
    c = screen;
    c.save();
    c.translate(19 * yaw, 6 + pitch * 8);
    c.saveLayer(
      area,
      Paint()..colorFilter = ColorFilter.mode(edge, BlendMode.srcIn),
    );
    c.drawPicture(art);
    c.restore();
    c.restore();
    c.saveLayer(area, Paint());
    c.drawPicture(art);
    glaze();
    c.restore();
    art.dispose();
    c.restore();
  }
}
