import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:serverflow_app/pages/auth_gate.dart';
import 'package:serverflow_app/pages/service_page.dart';

void main() {
  testWidgets('Shows HomePage when user is signed out', (tester) async {
    final mockAuth = MockFirebaseAuth(signedIn: false);
    final fakeFirestore = FakeFirebaseFirestore();

    await tester.pumpWidget(
      MaterialApp(
        home: AuthGate(auth: mockAuth, firestore: fakeFirestore),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('ServeFlow'), findsOneWidget);
    expect(find.text('New User Account'), findsOneWidget);
    expect(find.text('Login'), findsOneWidget);
  });

  testWidgets('Shows ServicePage and displays services when signed in',
          (tester) async {
        final mockAuth = MockFirebaseAuth(
          signedIn: true,
          mockUser: MockUser(uid: 'u1', email: 'student@unimas.my'),
        );
        final fakeFirestore = FakeFirebaseFirestore();

        await fakeFirestore.collection('services').add({
          'title': 'Laptop Repair',
          'description': 'Fast hardware and OS diagnostics.',
          'icon': 'tech',
          'createdAt': DateTime.now(),
        });

        await tester.pumpWidget(
          MaterialApp(
            home: ServicePage(auth: mockAuth, firestore: fakeFirestore),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('ServeFlow Services'), findsOneWidget);
        expect(find.text('Laptop Repair'), findsOneWidget);
      });
}