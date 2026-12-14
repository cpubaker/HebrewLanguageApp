import 'package:flutter_test/flutter_test.dart';
import 'package:hebrew_language_flutter/services/shared_preferences_json_map_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const store = SharedPreferencesJsonMapStore<String>(
    preferencesKey: 'test_store',
    fromJson: _fromJson,
    toJson: _toJson,
    isUsable: _isUsable,
    debugLabel: 'test store',
  );

  test('round-trips values and drops unusable ones', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});

    await store.save(<String, List<String>>{
      'group': <String>['a', '', 'b'],
    });

    expect(await store.load(), <String, List<String>>{
      'group': <String>['a', 'b'],
    });
  });

  test('returns an empty map for missing or corrupted data', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    expect(await store.load(), isEmpty);

    SharedPreferences.setMockInitialValues(<String, Object>{
      'test_store': '{not json',
    });
    expect(await store.load(), isEmpty);
  });
}

String _fromJson(Map<String, dynamic> json) => json['value'] as String? ?? '';

Map<String, dynamic> _toJson(String value) => <String, dynamic>{'value': value};

bool _isUsable(String value) => value.isNotEmpty;
