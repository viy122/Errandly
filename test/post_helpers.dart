import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> postTap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> postEnter(WidgetTester tester, String label, String value) async {
  final field = find.widgetWithText(TextFormField, label);
  await tester.ensureVisible(field);
  await tester.enterText(field, value);
}

Future<void> postDetails(
  WidgetTester tester, {
  String title = 'Deliver a parcel',
}) async {
  await postEnter(tester, 'Errand title', title);
  await postEnter(tester, 'Description', 'Deliver a sealed parcel.');
  await postTap(tester, find.text('Continue'));
}

Future<void> postLocations(WidgetTester tester) async {
  await postEnter(tester, 'Pickup address', 'Public pickup');
  await postEnter(tester, 'Delivery address', 'Public delivery');
  await postEnter(tester, 'Listing area / city', 'Nasugbu');
  await postTap(tester, find.text('Continue'));
}

Future<void> postToReview(WidgetTester tester) async {
  await postDetails(tester);
  await postLocations(tester);
  await postTap(tester, find.text('Continue'));
  await postEnter(tester, 'Item / purchase budget (₱)', '0');
  await postTap(tester, find.text('Review errand'));
}
