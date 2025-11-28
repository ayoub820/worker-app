import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app_ouvrier_main/app/app.dart';

void main() {
  testWidgets('SafeWork Pro - Login screen loads and navigates to Dashboard', (
    WidgetTester tester,
  ) async {
    // Lance l'application complète
    await tester.pumpWidget(const WorkerSafetyApp());

    // Vérifie que l'écran de connexion est bien affiché
    expect(find.text('SafeWork Pro'), findsOneWidget);
    expect(find.text('Worker Safety Management'), findsOneWidget);
    expect(find.text('Login'), findsOneWidget);
    expect(find.byIcon(Icons.security), findsOneWidget);

    // Remplit le formulaire rapidement
    await tester.enterText(find.byType(TextField).first, 'test@example.com');
    await tester.enterText(find.byType(TextField).last, '12345678');

    // Appuie sur Login
    await tester.tap(find.text('Login'));
    await tester.pump(); // commence l'animation du loading
    await tester.pump(
      const Duration(seconds: 3),
    ); // attend le fake delay de 2s + marge

    // Vérifie qu’on est bien arrivé sur le Dashboard
    expect(find.text('Dashboard'), findsOneWidget);
    expect(find.text('Welcome, John Doe'), findsOneWidget);
    expect(find.byType(BottomNavigationBar), findsOneWidget);
  });
}
