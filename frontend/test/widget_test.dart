import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mec_intel/main.dart';
import 'package:mec_intel/services/api_service.dart';
import 'package:mec_intel/providers/providers.dart';

void main() {
  testWidgets('App renders without crashing', (WidgetTester tester) async {
    final api = ApiService();
    final settings = SettingsProvider(api: api);

    await tester.pumpWidget(MecIntelApp(api: api, settings: settings));
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
