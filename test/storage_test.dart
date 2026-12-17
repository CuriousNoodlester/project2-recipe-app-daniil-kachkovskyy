import 'package:flutter_test/flutter_test.dart';
import 'package:projeto1/services/storage_service.dart';

void main() {
  test('Only six slots, reuse removed photo', () {
    expect(StorageService.slot(['photo1', 'photo3'], false), 'photo2');
    expect(
      () =>
          StorageService.slot(List.generate(6, (i) => 'photo${i + 1}'), false),
      throwsStateError,
    );
  });
  test('Only one tutorial', () {
    expect(() => StorageService.slot(['tutorial'], true), throwsStateError);
  });
  test('Limit uploads and formats', () {
    expect(
      StorageService.mime('meal.JPG', false, 3 * 1024 * 1024),
      'image/jpeg',
    );
    expect(
      StorageService.mime('steps.mp4', true, 25 * 1024 * 1024),
      'video/mp4',
    );
    expect(
      () => StorageService.mime('steps.mp4', true, 25 * 1024 * 1024 + 1),
      throwsStateError,
    );
    expect(
      () => StorageService.mime('steps.mov', true, 1200),
      throwsStateError,
    );
    expect(() => StorageService.mime('meal.jpg', false, 0), throwsStateError);
  });
}
