// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:simple_note_app/main.dart';

void main() {
  testWidgets('Add and delete a note', (WidgetTester tester) async {
    // Start the app
    await tester.pumpWidget(const PureAdvancedNoteApp());
    await tester.pumpAndSettle();

    // initially there should be a prompt text
    expect(find.text('Chưa có ghi chú nào.'), findsOneWidget);

    // enter a search term that would filter out anything
    await tester.enterText(find.byKey(const Key('search_field')), 'abc');
    expect(
      (tester.firstWidget(find.byKey(const Key('search_field'))) as TextField)
          .controller
          ?.text,
      'abc',
    );

    // tap the add button
    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();

    // enter a title and content using keys
    await tester.enterText(find.byKey(const Key('title_field')), 'Test note');
    await tester.enterText(find.byKey(const Key('content_field')), 'Nội dung');

    // save by tapping check icon
    await tester.tap(find.byIcon(Icons.check));
    await tester.pumpAndSettle();

    // after saving, the search field should be cleared so the note is visible
    expect(find.byKey(const Key('search_field')), findsOneWidget);
    expect(
      (tester.firstWidget(find.byKey(const Key('search_field'))) as TextField)
          .controller
          ?.text,
      '',
    );

    // the new note should appear in the list
    expect(find.text('Test note'), findsOneWidget);
    expect(find.text('Nội dung'), findsOneWidget);

    // delete the note by tapping trash icon
    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();

    // confirmation dialog should show
    expect(find.text('Xoá ghi chú'), findsOneWidget);
    await tester.tap(find.text('Xoá'));
    await tester.pumpAndSettle();

    // after deletion the placeholder text should return
    expect(find.text('Chưa có ghi chú nào.'), findsOneWidget);
  });
}
