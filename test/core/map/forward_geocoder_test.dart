import 'package:flutter_test/flutter_test.dart';
import 'package:gatewan/core/map/forward_geocoder.dart';

void main() {
  test('forward search finds Tehran', () {
    final g = ForwardGeocoder();
    final res = g.search('Tehran', limit: 5);
    expect(res, isNotEmpty);
    expect(res.first.place.name, contains('Tehran'));
  });

  test('empty query returns empty', () {
    final g = ForwardGeocoder();
    expect(g.search('   '), isEmpty);
  });
}
