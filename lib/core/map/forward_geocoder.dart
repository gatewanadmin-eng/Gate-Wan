import 'package:geonames_offline/geonames_offline.dart';
// ignore: implementation_imports
import 'package:geonames_offline/src/data/cities15000.dart'
    show cities15000DatasetBytes;
// ignore: implementation_imports
import 'package:geonames_offline/src/format.dart'
    show DecodedDataset, decodeDataset;

/// A forward-geocoding match: a populated place plus its coordinates.
class ForwardGeocodeMatch {
  const ForwardGeocodeMatch(this.place);
  final GeoPlace place;

  String get label =>
      '${place.name}, ${place.admin1Name ?? ''}, ${place.countryName}'
          .replaceAll(', ,', ',')
          .trim();
}

/// Searches populated places by name, offline, using the bundled GeoNames
/// dataset. Returns matches sorted with prefix matches first.
class ForwardGeocoder {
  ForwardGeocoder() : _dataset = decodeDataset(cities15000DatasetBytes());

  final DecodedDataset _dataset;
  List<GeoPlace>? _places;

  List<GeoPlace> get _allPlaces {
    final cached = _places;
    if (cached != null) return cached;
    final built = List<GeoPlace>.generate(_dataset.length, _dataset.placeAt);
    _places = built;
    return built;
  }

  /// Returns up to [limit] places whose name contains [query].
  List<ForwardGeocodeMatch> search(String query, {int limit = 20}) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return const <ForwardGeocodeMatch>[];

    final prefix = <GeoPlace>[];
    final contains = <GeoPlace>[];
    for (final place in _allPlaces) {
      final name = place.name.toLowerCase();
      if (name.startsWith(q)) {
        prefix.add(place);
      } else if (name.contains(q)) {
        contains.add(place);
      }
    }
    prefix.sort((a, b) => a.name.compareTo(b.name));
    contains.sort((a, b) => a.name.compareTo(b.name));

    final out = <ForwardGeocodeMatch>[];
    for (final place in [...prefix, ...contains]) {
      if (out.length >= limit) break;
      out.add(ForwardGeocodeMatch(place));
    }
    return out;
  }
}
