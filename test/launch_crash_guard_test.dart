import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('launch never exits and no firebase_analytics ships', () {
    final splash = File('lib/features/splash/presentation/pages/splash_page.dart').readAsStringSync();
    expect(splash.contains('exit('), isFalse);
    expect(File('pubspec.yaml').readAsStringSync().contains('firebase_analytics:'), isFalse);
    expect(File('lib/main.dart').readAsStringSync().contains('timeout'), isTrue);
  });
}
