import 'package:campura_one_student/src/school_connection.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('normalizes a school HTTPS origin', () {
    expect(
      SchoolConnection.readBaseUri(' HTTPS://School.Example.EDU/ '),
      isNull,
    );
    expect(
      SchoolConnection.readBaseUri('HTTPS://School.Example.EDU/')?.toString(),
      'https://school.example.edu',
    );
    expect(
      SchoolConnection.readBaseUri('https://school.example.edu:8443')
          ?.toString(),
      'https://school.example.edu:8443',
    );
    expect(
      SchoolConnection.readBaseUri('https://school.example.edu:443')
          ?.toString(),
      'https://school.example.edu',
    );
  });

  test('rejects missing and unsafe origins', () {
    for (final value in [
      '',
      '   ',
      'http://school.example.edu',
      'school.example.edu',
      'https://user:password@school.example.edu',
      'https://school.example.edu/api',
      'https://school.example.edu?schoolID=1',
      'https://school.example.edu?',
      'https://school.example.edu#fragment',
      'https://school.example.edu#',
      'https:///api',
      'https://school.example.edu:',
      'https://school.example.edu:0',
      'https://school.example.edu:65536',
      'https://school.example.edu /',
      'https://school.example.edu\\api',
    ]) {
      expect(SchoolConnection.readBaseUri(value), isNull, reason: value);
    }
  });
}
