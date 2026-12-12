import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kk_thotix_m3aak/theme/app_palette.dart';
import 'package:kk_thotix_m3aak/utill/app_constants.dart';

void main() {
  group('M3aak Brand, Domain & Port Isolation Verification', () {
    test('AppConstants preserves M3aak HTTPS domain and brand identity', () {
      expect(AppConstants.appName, 'M3aak');
      expect(AppConstants.slogan, 'M3aak Marketplace');
      expect(
        AppConstants.baseUrl,
        anyOf(
          'https://ma3ak.thotix.net',
          'https://ma3ak-v2.191.215.45.250.sslip.io',
        ),
      );
      expect(AppConstants.baseUrl.startsWith('https://'), isTrue);
      expect(
        AppConstants.baseUrl.contains('adel-pharmacy'),
        isFalse,
        reason: 'Must never point to Adel Pharmacy domain',
      );
    });

    test('AppPalette preserves M3aak royal purple & logo mint branding', () {
      expect(AppPalette.primary, const Color(0xFF4B158C));
      expect(AppPalette.primaryDeep, const Color(0xFF2C0166));
      expect(AppPalette.secondary, const Color(0xFF16E0B3));
    });

    test('lib/ contains zero leaked Adel Pharmacy package imports or domains',
        () {
      final Directory libDir = Directory('lib');
      expect(libDir.existsSync(), isTrue);

      final List<String> leaks = <String>[];
      for (final FileSystemEntity entity in libDir.listSync(recursive: true)) {
        if (entity is File && entity.path.endsWith('.dart')) {
          final String content = entity.readAsStringSync();
          if (content.contains('kk_thotix_adelpharmacy') ||
              content.contains('adel-pharmacy.thotix.net')) {
            leaks.add(entity.path);
          }
        }
      }
      expect(leaks, isEmpty, reason: 'Found Adel Pharmacy leaks in: $leaks');
    });

    test('Arabic and English language JSON files are valid and contain ported keys',
        () {
      for (final String lang in <String>['ar', 'en']) {
        final File file = File('assets/language/$lang.json');
        expect(file.existsSync(), isTrue, reason: 'Missing $lang.json');

        final dynamic decoded = jsonDecode(file.readAsStringSync());
        expect(decoded, isA<Map<String, dynamic>>());
        final Map<String, dynamic> map = decoded as Map<String, dynamic>;

        expect(map['view_all_results_for'], isNotNull,
            reason: 'Missing view_all_results_for in $lang.json');
        expect((map['view_all_results_for'] as String).trim(), isNotEmpty);
        expect(map['products'], isNotNull);
        expect(map['search_product'], isNotNull);
        expect(map['out_of_stock'], isNotNull);
      }

      final Map<String, dynamic> ar =
          jsonDecode(File('assets/language/ar.json').readAsStringSync())
              as Map<String, dynamic>;
      final Map<String, dynamic> en =
          jsonDecode(File('assets/language/en.json').readAsStringSync())
              as Map<String, dynamic>;
      expect(ar['view_all_results_for'], 'عرض كل النتائج لـ');
      expect(en['view_all_results_for'], 'View all results for');
    });

    test('AndroidManifest declares allowBackup=false and removes REQUEST_INSTALL_PACKAGES',
        () {
      final String manifest =
          File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
      expect(manifest.contains('android:allowBackup="false"'), isTrue);
      expect(manifest.contains('REQUEST_INSTALL_PACKAGES" tools:node="remove"'),
          isTrue);
    });
  });
}
