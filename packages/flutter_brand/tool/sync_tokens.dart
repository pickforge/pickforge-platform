import 'dart:convert';
import 'dart:io';

String color(String value) {
  if (value.startsWith('#')) return 'Color(0xFF${value.substring(1)})';
  final parts = value
      .substring(5, value.length - 1)
      .split(',')
      .map(double.parse)
      .toList();
  final octets = [parts.last * 255, ...parts.take(3)];
  final hex = octets
      .map((n) => n.round().toRadixString(16).padLeft(2, '0'))
      .join()
      .toUpperCase();
  return 'Color(0x$hex)';
}

void writeBrasaEditorial(StringBuffer out, Map pack) {
  final shadow = pack['softFloat'];
  final heights = pack['buttonHeight'];
  out.writeln('\nabstract final class ForgeBrasaEditorial {');
  pack['colors'].forEach((key, value) {
    out.writeln('  static const $key = ${color(value)};');
  });
  out.writeln("""  static const softFloat = BoxShadow(
    offset: Offset(${shadow['x']}, ${shadow['y']}),
    blurRadius: ${shadow['blur']},
    spreadRadius: ${shadow['spread']},
    color: ${color(shadow['color'])},
  );
  static const double primaryHeight = ${heights['primary']};
  static const double secondaryHeight = ${heights['secondary']};
  static const double stageHeight = ${heights['stage']};
  static const double stageBust = ${pack['stageBust']};
  static const state = Duration(milliseconds: ${pack['durationsMs']['state']});
  static const panel = Duration(milliseconds: ${pack['durationsMs']['panel']});
}""");
}

void writeAppScale(StringBuffer out, Map typography) {
  out.writeln('\nabstract final class ForgeAppScale {');
  final roles = <String, Map>{};
  typography['appScale'].forEach((name, style) {
    // `code` is the Dart name of the command role.
    roles[name == 'command' ? 'code' : name] = style;
    if (style['desktop'] != null) {
      roles['${name}Desktop'] = {...style, ...style['desktop']};
    }
  });
  for (final MapEntry(key: role, value: style) in roles.entries) {
    final family = typography['families'][style['family']]['primary'];
    final tracking = style['tracking'] as String?;
    out.writeln(
      '''  static const $role = TextStyle(
    fontFamily: '$family',
    package: 'pickforge_brand',
    fontSize: ${style['sizeSp']},
    fontWeight: FontWeight.w${style['weight']},
    height: ${style['lineHeight'] ?? '${style['lineHeightSp']} / ${style['sizeSp']}'},''',
    );
    if (style['features']?.contains('tnum') == true) {
      out.writeln('    fontFeatures: [FontFeature.tabularFigures()],');
    }
    if (tracking != null) {
      out.writeln(
        "    letterSpacing: ${style['sizeSp']} * ${tracking.replaceFirst('em', '')},",
      );
    }
    if (style['color'] != null || role == 'stateLabel') {
      out.writeln("    color: ForgeColors.${style['color'] ?? 'muted'},");
    }
    out.writeln('  );');
  }
  out.writeln('}');
}

String generate(Map<String, dynamic> data) {
  if (data['version'] != '3.6.0')
    throw FormatException('Expected Pontilhado 3.6.0');
  final out = StringBuffer(
    '''// Generated from design-tokens.v3.json v3.6.0 by tool/sync_tokens.dart.
import 'package:flutter/widgets.dart';
''',
  );
  void group(String name, Map values) {
    out.writeln('\nabstract final class Forge$name {');
    values.forEach((key, v) {
      final type = v is num ? 'double ' : '';
      out.writeln('  static const $type$key = $v;');
    });
    out.writeln('}');
  }

  group('Colors', {
    for (final e in data['colors'].entries) e.key: color(e.value['value']),
  });
  writeBrasaEditorial(out, data['themePacks']['brasa-editorial']);
  writeAppScale(out, data['typography']);
  final roles = (data['statusRoles'] as Map).entries.where(
    (role) => role.value['meaning'] != null,
  );
  out.writeln('''

/// What a small icon or a short word means. Never a fill or a card edge, and
/// never the light of a character, which is `ForgeTheme.accent`.
enum ForgeStatus {''');
  for (final role in roles) {
    if (role.key != roles.first.key) out.writeln();
    out.writeln('  /// ${role.value['meaning']}.');
    final end = role.key == roles.last.key ? ';' : ',';
    out.writeln('  ${role.key}(ForgeColors.${role.value['foreground']})$end');
  }
  out.writeln('''

  const ForgeStatus(this.color);
  final Color color;
}''');
  group('Accents', {
    for (final a in data['botAccents']) a['id']: color(a['hex']),
  });
  group('Radii', {for (final e in data['radii'].entries) e.key: e.value['px']});
  final layout = data['spacing']['layout'];
  group('Spacing', {
    ...data['spacing']['scalePx'],
    for (final k in [
      'listRowMinHeight',
      'touchTargetMin',
      'approvalCtaHeight',
      'appHeaderHeight',
      'bubbleGutter',
      'bubbleGap',
      'iconButton',
    ])
      k: layout['${k}Px'],
  });
  group('Focus', {
    'width': data['focus']['outlineWidthPx'],
    'offset': data['focus']['outlineOffsetPx'],
  });
  out.writeln('\nenum ForgeDensity {');
  for (final e in data['density'].entries) {
    final d = e.value;
    final end = e.key == data['density'].keys.last ? ';' : ',';
    out.writeln(
      "  ${e.key}(${d['rowMinHeightPx']}, ${d['controlMinHeightPx']}, ${d['sectionPaddingPx']})$end",
    );
  }
  out.writeln('''

  const ForgeDensity(this.rowHeight, this.controlHeight, this.sectionPadding);
  final double rowHeight;
  final double controlHeight;
  final double sectionPadding;
}''');
  final m = data['motion'], b = m['marble'], r = m['reducedMotion'];
  String duration(int ms) => 'Duration(milliseconds: $ms)';
  group('Motion', {
    'easeForge': "Cubic(${m['curve']['cubicBezier'].join(', ')})",
    'easeExit': "Cubic(${m['exitCurve']['cubicBezier'].join(', ')})",
    for (final k in [
      'press',
      'exit',
      'state',
      'panel',
      'compact',
      'media',
      'copyFeedback',
    ])
      k: duration(m['durationsMs'][k]['ms']),
    'bustFps': b['fps'].toString(),
    'bustStep': duration(b['stepMs']),
    'bustBodyTau': duration(b['bodyTauMs']),
    'staticAzimuth': r['bustStaticAzimuthDeg'],
    'staticGlow': r['bustStaticGlow'],
  });
  return out.toString();
}

String snapshot() => generate(
  jsonDecode(File('../brand/tokens/design-tokens.v3.json').readAsStringSync()),
);
void main(List<String> args) {
  final file = File('lib/src/tokens.g.dart');
  switch (args) {
    case ['--write']:
      file.writeAsStringSync(snapshot());
    case ['--check']:
      if (!file.existsSync() || file.readAsStringSync() != snapshot()) {
        stderr.writeln(
          'Stale tokens. Run fvm dart run tool/sync_tokens.dart --write',
        );
        exitCode = 1;
      }
    default:
      stderr.writeln('Use --write or --check');
      exitCode = 64;
  }
}
