import 'package:geolocator/geolocator.dart' hide Position;
import 'package:geonames_offline/geonames_offline.dart';
import 'package:maplibre/maplibre.dart';
import 'package:material_ui/material_ui.dart';

/// Simple map-based location picker. Returns the selected [Position] or null.
class MapPage extends StatefulWidget {
  const MapPage({super.key, this.initial});

  final Position? initial;

  @override
  State<MapPage> createState() => _MapPageState();
}

class _MapPageState extends State<MapPage> {
  late Position _selected;
  String? _placeName;
  bool _locating = false;
  String? _locationError;
  final _geocoder = GeonamesReverseGeocoder.cities15000();

  @override
  void initState() {
    super.initState();
    _selected = widget.initial ?? Position(0, 0);
    _resolvePlace();
  }

  void _resolvePlace() {
    final hit = _geocoder.nearest(
      _selected.lat.toDouble(),
      _selected.lng.toDouble(),
    );
    if (hit == null) {
      setState(() => _placeName = null);
      return;
    }
    final p = hit.place;
    setState(() {
      _placeName =
          '${p.name}, ${p.admin1Name ?? ''}, ${p.countryName}'.replaceAll(', ,', ',');
    });
  }

  Future<void> _useCurrentLocation() async {
    setState(() {
      _locating = true;
      _locationError = null;
    });
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        throw const LocationServiceDisabledException();
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        throw const PermissionDeniedException('denied');
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
      if (!mounted) return;
      setState(() {
        _selected = Position(pos.longitude, pos.latitude);
      });
      _resolvePlace();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _locationError = e.toString();
      });
    } finally {
      if (mounted) {
        setState(() => _locating = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pick location'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop<Position>(_selected),
            child: const Text('Confirm'),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: MapLibreMap(
              options: MapOptions(
                initCenter: _selected,
                initZoom: 12,
              ),
              onEvent: (event) {
                if (event is MapEventClick) {
                  setState(() => _selected = event.point);
                  _resolvePlace();
                }
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Lat: ${_selected.lat.toDouble().toStringAsFixed(6)}, '
                        'Lng: ${_selected.lng.toDouble().toStringAsFixed(6)}',
                      ),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: _locating ? null : _useCurrentLocation,
                      icon: _locating
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.my_location_rounded),
                      label: const Text('My location'),
                    ),
                  ],
                ),
                if (_placeName != null) Text(_placeName!),
                if (_locationError != null)
                  Text(
                    _locationError!,
                    style: const TextStyle(color: Colors.red),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
