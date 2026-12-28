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

  @override
  void initState() {
    super.initState();
    _selected = widget.initial ?? Position(0, 0);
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
      body: MapLibreMap(
        options: MapOptions(
          initCenter: _selected,
          initZoom: 12,
        ),
        onEvent: (event) {
          if (event is MapEventClick) {
            setState(() => _selected = event.point);
          }
        },
      ),
    );
  }
}
