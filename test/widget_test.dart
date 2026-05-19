import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ghost_inventory/app_dependencies.dart';
import 'package:ghost_inventory/main.dart';
import 'package:ghost_inventory/screens/main_shell.dart';
import 'package:ghost_inventory/widgets/phone_viewport.dart';

void main() {
  testWidgets('default app blocks when Supabase config is missing', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const GhostInventoryApp());
    await tester.pumpAndSettle();

    expect(find.text('Supabase configuration required'), findsOneWidget);
    expect(find.text('Welcome back'), findsNothing);
  });

  testWidgets('dashboard renders model-driven closet content', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      GhostInventoryApp(dependencies: AppDependencies.demo()),
    );
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Welcome back'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pumpAndSettle();

    expect(find.text('Total Net Worth'), findsOneWidget);
    expect(find.text('Peak Resale Watchlist'), findsOneWidget);
    expect(find.text('Digital Closet'), findsOneWidget);
    expect(find.text('Air Jordan 1 Chicago'), findsWidgets);
    expect(find.text('Sell'), findsWidgets);

    await tester.tap(find.text('PROFILE'));
    await tester.pumpAndSettle();

    expect(find.text('alex@ghost.app'), findsWidgets);
    expect(find.text('Sign out'), findsOneWidget);
  });

  testWidgets('desktop preview is constrained to phone width', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      GhostInventoryApp(dependencies: AppDependencies.demo()),
    );
    await tester.pump(const Duration(milliseconds: 400));

    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pumpAndSettle();

    expect(tester.getSize(find.byType(MainShell)).width, kPhoneMaxWidth);
  });

  testWidgets('sign up page can create an account and enter the app', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      GhostInventoryApp(dependencies: AppDependencies.demo()),
    );
    await tester.pump(const Duration(milliseconds: 400));

    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();

    expect(find.text('Start your closet'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Full name'),
      'Sam Vault',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email'),
      'sam@example.com',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      'vaultsync',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Confirm password'),
      'vaultsync',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Create account'));
    await tester.pumpAndSettle();

    expect(find.text('Total Net Worth'), findsOneWidget);
  });

  testWidgets('inventory add and edit form updates an item', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      GhostInventoryApp(dependencies: AppDependencies.demo()),
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('ITEMS'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.photo_camera_outlined).last);
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Item name'),
      'Test Jacket',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Category'),
      'Apparel',
    );
    await tester.enterText(find.widgetWithText(TextFormField, 'Paid'), '100');
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Current value'),
      '140',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Save item'));
    await tester.pumpAndSettle();

    expect(find.text('Test Jacket'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.more_horiz).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Item name'),
      'Edited Jacket',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Update item'));
    await tester.pumpAndSettle();

    expect(find.text('Edited Jacket'), findsOneWidget);
    expect(find.text('Test Jacket'), findsNothing);
  });
}
