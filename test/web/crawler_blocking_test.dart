import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('robots.txt blocks the well-known AI crawlers', () {
    final txt = File('web/robots.txt').readAsStringSync();
    for (final bot in [
      'GPTBot',
      'ClaudeBot',
      'CCBot',
      'Google-Extended',
      'Bytespider',
      'PerplexityBot',
    ]) {
      expect(
        RegExp('User-agent: $bot\\nDisallow: /\\n').hasMatch(txt),
        isTrue,
        reason: '$bot must be disallowed',
      );
    }
  });

  test('index.html tells crawlers not to index and has no body content', () {
    final html = File('web/index.html').readAsStringSync();
    expect(html, contains('<meta name="robots" content="noindex'));
    expect(html, contains('noai'));
    // Minimal shell: content comes from JavaScript only.
    final body = RegExp(r'<body>([\s\S]*)</body>').firstMatch(html)!.group(1)!;
    final visible = body
        .replaceAll(RegExp(r'<!--[\s\S]*?-->'), '')
        .replaceAll(RegExp(r'<script[\s\S]*?</script>'), '')
        .trim();
    expect(visible, isEmpty);
  });
}
