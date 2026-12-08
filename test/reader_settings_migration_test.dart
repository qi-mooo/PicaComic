import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pica_comic/base.dart';
import 'package:pica_comic/foundation/app.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory directory;

  setUpAll(() {
    directory = Directory.systemTemp.createTempSync('pica-reader-settings-');
    App.dataPath = directory.path;
  });
  tearDownAll(() => directory.deleteSync(recursive: true));

  test('old fork settings preserve the toggle without enabling Codeberg',
      () async {
    for (final enabled in ['0', '1']) {
      final data = Appdata();
      final old = data.settings.take(106).toList()..[105] = enabled;
      final file = File('${directory.path}/settings');
      await file.writeAsString(jsonEncode(old));
      await data.readSettings();
      expect(data.settings[113], enabled);
      expect(data.settings[105], '0');
      expect(data.settings[108], '0.5');
      final reloaded = Appdata();
      await reloaded.readSettings();
      expect(reloaded.settings, data.settings);
      expect((jsonDecode(await file.readAsString()) as List).length, 114);
    }
  });

  test('upstream settings keep Codeberg and use the seamless default',
      () async {
    final data = Appdata();
    final upstream = data.settings.take(113).toList()..[105] = '1';
    await File('${directory.path}/settings')
        .writeAsString(jsonEncode(upstream));
    await data.readSettings();
    expect(data.settings[105], '1');
    expect(data.settings[113], '1');
  });

  test('per-comic seamless choices migrate and persist independently',
      () async {
    final file = File('${directory.path}/comic_specific_settings.json');
    await file.writeAsString(jsonEncode({
      'book@test': {'enabled': true, '105': '0'},
      'new@test': {'enabled': true, '105': '0', '113': '1'},
    }));
    final data = Appdata();
    await data.readComicSpecificSettings();
    expect(data.getReaderSetting('book', 'test', 113), '0');
    expect(data.getReaderSetting('new', 'test', 113), '1');
    final reloaded = Appdata();
    await reloaded.readComicSpecificSettings();
    expect(reloaded.getReaderSetting('book', 'test', 113), '0');
    expect(
        (jsonDecode(await file.readAsString())['book@test'] as Map)
            .containsKey('105'),
        isFalse);
  });
}
