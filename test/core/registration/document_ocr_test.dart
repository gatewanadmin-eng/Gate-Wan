import 'package:flutter_test/flutter_test.dart';
import 'package:gatewan/core/registration/document_ocr_service.dart';

void main() {
  const service = DocumentOcrService();

  test('parses labeled fields', () {
    const raw = 'First name: John\nLast name: Doe\nDate of birth: 1990/05/12\nDocument number: 1234567890';
    final r = service.parseText(raw);
    expect(r.firstName, 'John');
    expect(r.lastName, 'Doe');
    expect(r.dateOfBirth, '1990-05-12');
    expect(r.documentNumber, '1234567890');
  });

  test('normalizes Persian digits in dates', () {
    const raw = 'تاریخ تولد: ۱۳۷۰/۰۲/۱۵\nنام: علی\nنام خانوادگی: رضایی';
    final r = service.parseText(raw);
    expect(r.firstName, 'علی');
    expect(r.lastName, 'رضایی');
    expect(r.dateOfBirth, '1370-02-15');
  });

  test('fallback extracts date from unlabeled text', () {
    const raw = 'John Doe\n1985-03-22\n9876543210';
    final r = service.parseText(raw);
    expect(r.firstName, 'John');
    expect(r.lastName, 'Doe');
    expect(r.dateOfBirth, '1985-03-22');
  });
}
