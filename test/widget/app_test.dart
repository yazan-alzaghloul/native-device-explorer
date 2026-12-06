import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:native_device_explorer/src/app/app.dart';
import 'package:native_device_explorer/src/app/providers.dart';
import 'package:native_device_explorer/src/domain/device_info_repository.dart';
import 'package:native_device_explorer/src/native/android/android_device_info_repository.dart';
import 'package:native_device_explorer/src/native/ios/ios_device_info_repository.dart';
import 'package:native_device_explorer/src/native/unsupported_device_info_repository.dart';

import '../support/fakes.dart';

Future<void> pumpApp(WidgetTester tester, DeviceInfoRepository repo, {Size size = const Size(400, 860)}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(ProviderScope(
    overrides: [deviceInfoRepositoryProvider.overrideWithValue(repo)],
    child: const NativeDeviceExplorerApp(),
  ));
  await tester.pumpAndSettle();
}

Future<void> openSection(WidgetTester tester, String label) async {
  await tester.tap(find.byTooltip('Open navigation menu'));
  await tester.pumpAndSettle();
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('overview shows device data and the platform badge (Android)', (tester) async {
    await pumpApp(tester, AndroidDeviceInfoRepository(api: FakeAndroidNativeApi()));
    expect(find.text('Google Pixel 8'), findsOneWidget);
    expect(find.descendant(of: find.byType(PlatformBadge), matching: find.text('JNIgen')), findsOneWidget,
        reason: 'compact badge at phone width');
    expect(find.text('Physical device'), findsOneWidget);
    expect(find.text('82%'), findsOneWidget);
  });

  testWidgets('iOS battery page marks values the platform does not expose', (tester) async {
    await pumpApp(tester, IOSDeviceInfoRepository(api: FakeIosNativeApi()));
    expect(find.descendant(of: find.byType(PlatformBadge), matching: find.text('FFIgen')), findsOneWidget);
    await openSection(tester, 'Battery');
    expect(find.text('Not exposed by iOS public APIs'), findsWidgets);
    expect(find.text('—'), findsOneWidget, reason: 'unknown simulator level');
  });

  testWidgets('a failing native call shows an error card that retries', (tester) async {
    final api = FakeAndroidNativeApi()..onStorage = () => throw StateError('disk on fire');
    await pumpApp(tester, AndroidDeviceInfoRepository(api: api));
    await openSection(tester, 'Storage');
    expect(find.text('Native call failed'), findsOneWidget);
    expect(find.textContaining('disk on fire'), findsOneWidget);

    api.onStorage = FakeAndroidNativeApi().onStorage;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('Native call failed'), findsNothing);
    expect(find.text('App-accessible storage'), findsOneWidget);
  });

  testWidgets('unsupported host platform is reported explicitly', (tester) async {
    await pumpApp(tester, UnsupportedDeviceInfoRepository());
    expect(find.text('Not supported here'), findsOneWidget);
  });

  testWidgets('inspector runs an operation and shows its result', (tester) async {
    await pumpApp(tester, AndroidDeviceInfoRepository(api: FakeAndroidNativeApi()));
    await openSection(tester, 'Inspector');
    expect(find.text('android.os.Build.MODEL'), findsOneWidget);

    final runButtons = find.byTooltip('Execute native call');
    await tester.tap(runButtons.first);
    await tester.pumpAndSettle();
    expect(find.textContaining('SUCCESS'), findsOneWidget);
  });

  testWidgets('survives a zero-size viewport (Android startup/resume)', (tester) async {
    await pumpApp(tester, AndroidDeviceInfoRepository(api: FakeAndroidNativeApi()), size: const Size(400, 860));
    tester.view.physicalSize = Size.zero;
    await tester.pump();
    expect(tester.takeException(), isNull);
    tester.view.physicalSize = const Size(400, 860);
    await tester.pumpAndSettle();
    expect(find.text('Google Pixel 8'), findsOneWidget);
  });

  testWidgets('wide layout uses a navigation rail', (tester) async {
    await pumpApp(tester, IOSDeviceInfoRepository(api: FakeIosNativeApi()), size: const Size(1300, 900));
    expect(find.byType(NavigationRail), findsOneWidget);
    await tester.tap(find.text('Hardware'));
    await tester.pumpAndSettle();
    expect(find.text('Processor'), findsOneWidget);
  });
}
