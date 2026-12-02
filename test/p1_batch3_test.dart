import 'package:flutter_test/flutter_test.dart';
import 'package:project_reminders/single_instance.dart';

void main() {
  test('single instance: second launch returns null', () async {
    var signaled = 0;
    final first = await SingleInstance.acquire(47123, () => signaled++);
    expect(first, isNotNull);
    final second = await SingleInstance.acquire(47123, () {});
    expect(second, isNull);
    await Future.delayed(const Duration(milliseconds: 50));
    expect(signaled, 1);
    await first!.release();
  });
}