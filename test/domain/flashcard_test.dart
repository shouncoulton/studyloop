import 'package:flutter_test/flutter_test.dart';
import 'package:studyloop/domain/flashcard.dart';

void main() {
  test('normalizeTags trims, lower-cases and removes duplicates', () {
    expect(normalizeTags(' Biology, chapter 3 ,biology,, '),
        'biology,chapter 3');
  });

  test('normalizeTags of blank input is empty', () {
    expect(normalizeTags('  ,  '), '');
  });
}
