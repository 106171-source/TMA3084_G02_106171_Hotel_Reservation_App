import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:free_map/free_map.dart';
import 'package:geolocator/geolocator.dart';

/// One hotel read from the Firestore `hotels` collection.
class _Hotel {
  const _Hotel({required this.name, required this.point});

  final String name;
  final LatLng point;
}

/// Reads a Firestore value as a double, whether it is a number or text.
double? _toDouble(Object? value) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value.trim());
  return null;
}

class MapPage extends StatefulWidget {
  const MapPage({
    super.key,
    this.isLocationServiceEnabled,
    this.checkLocationPermission,
    this.requestLocationPermission,
    this.loadHotels = true,
  });

  @visibleForTesting
  final Future<bool> Function()? isLocationServiceEnabled;

  @visibleForTesting
  final Future<LocationPermission> Function()? checkLocationPermission;

  @visibleForTesting
  final Future<LocationPermission> Function()? requestLocationPermission;

  @visibleForTesting
  final bool loadHotels;

  @override
  State<MapPage> createState() => _MapPageState();
}

class _MapPageState extends State<MapPage> {
  // FCSIT, UNIMAS: the map opens centred here (1.4647 N, 110.4272 E).
  static const LatLng _fcsit = LatLng(1.4647, 110.4272);
  static const double _startZoom = 16.0;

  late final MapController _map;
  List<_Hotel> _hotels = [];
  LatLng? _me;

  // The hotel closest to FCSIT, and how far it is (in metres).
  _Hotel? _nearestToFcsit;
  double _nearestToFcsitMetres = 0;

  @override
  void initState() {
    super.initState();
    _map = MapController();
    if (widget.loadHotels) {
      _loadHotels();
    }
  }

  @override
  void dispose() {
    _map.dispose();
    super.dispose();
  }

  void _say(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  String _distanceText(double metres) => metres < 1000
      ? '${metres.round()} m'
      : '${(metres / 1000).toStringAsFixed(1)} km';

  // ---------- Part B2: hotels from Firestore ----------

  Future<void> _loadHotels() async {
    try {
      final snap = await FirebaseFirestore.instance.collection('hotels').get();
      final list = <_Hotel>[];
      for (final doc in snap.docs) {
        final data = doc.data();
        // Accepts a number (1.454) and also text ("110.446") for coordinates.
        final lat = _toDouble(data['latitude']);
        final lng = _toDouble(data['longitude']);
        if (lat != null && lng != null) {
          list.add(
            _Hotel(
              // The hotel name may be stored as `name` or `Hotel`.
              name: (data['name'] ?? data['Hotel'] ?? doc.id).toString(),
              point: LatLng(lat, lng),
            ),
          );
        }
      }

      // Find the hotel closest to FCSIT.
      _Hotel? closest;
      var closestMetres = double.infinity;
      for (final hotel in list) {
        final metres = Geolocator.distanceBetween(
          _fcsit.latitude,
          _fcsit.longitude,
          hotel.point.latitude,
          hotel.point.longitude,
        );
        if (metres < closestMetres) {
          closestMetres = metres;
          closest = hotel;
        }
      }

      if (!mounted) return;
      setState(() {
        _hotels = list;
        _nearestToFcsit = closest;
        _nearestToFcsitMetres = closest == null ? 0 : closestMetres;
      });
    } on FirebaseException catch (e) {
      _say('Could not load hotels: ${e.message}');
    }
  }

  // ---------- Part B3 and B4: GPS, nearest hotel, permission denied ----------

  Future<Position?> _getPosition() async {
    final enabled =
        await (widget.isLocationServiceEnabled?.call() ??
            Geolocator.isLocationServiceEnabled());
    if (!enabled) {
      _say('Location is turned off. Turn it on to find the nearest hotel.');
      return null;
    }

    var permission =
        await (widget.checkLocationPermission?.call() ??
            Geolocator.checkPermission());
    if (permission == LocationPermission.denied) {
      permission =
          await (widget.requestLocationPermission?.call() ??
              Geolocator.requestPermission());
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      _say(
        'Location permission denied. Allow it in Settings to find '
        'the nearest hotel.',
      );
      return null;
    }
    return Geolocator.getCurrentPosition();
  }

  Future<void> _locateMe() async {
    final position = await _getPosition();
    if (position == null || !mounted) return;

    final me = LatLng(position.latitude, position.longitude);
    setState(() => _me = me);
    _map.move(me, 16);
    _showNearest(position);
  }

  void _showNearest(Position position) {
    if (_hotels.isEmpty) {
      _say('No hotels found in Firestore yet.');
      return;
    }

    _Hotel? nearest;
    var nearestMetres = double.infinity;
    for (final hotel in _hotels) {
      final metres = Geolocator.distanceBetween(
        position.latitude,
        position.longitude,
        hotel.point.latitude,
        hotel.point.longitude,
      );
      if (metres < nearestMetres) {
        nearestMetres = metres;
        nearest = hotel;
      }
    }

    _say(
      'Nearest hotel: ${nearest!.name}, ${_distanceText(nearestMetres)} away',
    );
  }

  // ---------- UI ----------

  @override
  Widget build(BuildContext context) {
    final key = dotenv.env['MAPTILER_KEY'] ?? '';
    final nearestToFcsit = _nearestToFcsit;

    return Scaffold(
      appBar: AppBar(title: const Text('Hotel Map'), centerTitle: true),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _map,
            options: const MapOptions(
              initialCenter: _fcsit,
              initialZoom: _startZoom,
              minZoom: 5.0,
              maxZoom: 20.0,
            ),
            children: [
              TileLayer(
                urlTemplate:
                    'https://api.maptiler.com/maps/openstreetmap/{z}/{x}/{y}.jpg'
                    '?key=$key',
                userAgentPackageName: 'com.example.hotel_reservation_app',
              ),
              MarkerLayer(
                rotate: true,
                markers: [
                  // FCSIT marker: sits exactly at the centre of the map.
                  const Marker(
                    point: _fcsit,
                    width: 48,
                    height: 48,
                    child: Tooltip(
                      message: 'FCSIT, UNIMAS',
                      triggerMode: TooltipTriggerMode.tap,
                      child: Icon(Icons.school, color: Colors.indigo, size: 38),
                    ),
                  ),
                  for (final hotel in _hotels)
                    if (identical(hotel, nearestToFcsit))
                      // The hotel nearest to FCSIT: bigger, orange, with a star.
                      Marker(
                        point: hotel.point,
                        width: 60,
                        height: 60,
                        child: Tooltip(
                          message:
                              'Nearest hotel to FCSIT: ${hotel.name}, '
                              '${_distanceText(_nearestToFcsitMetres)} away',
                          triggerMode: TooltipTriggerMode.tap,
                          child: const Stack(
                            alignment: Alignment.center,
                            children: [
                              Icon(Icons.hotel, color: Colors.orange, size: 46),
                              Positioned(
                                top: 0,
                                right: 4,
                                child: Icon(
                                  Icons.star,
                                  color: Colors.amber,
                                  size: 22,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    else
                      Marker(
                        point: hotel.point,
                        width: 44,
                        height: 44,
                        child: Tooltip(
                          message: hotel.name,
                          triggerMode: TooltipTriggerMode.tap,
                          child: const Icon(
                            Icons.hotel,
                            color: Colors.red,
                            size: 36,
                          ),
                        ),
                      ),
                  if (_me != null)
                    Marker(
                      point: _me!,
                      width: 44,
                      height: 44,
                      child: const Tooltip(
                        message: 'You are here',
                        triggerMode: TooltipTriggerMode.tap,
                        child: Icon(
                          Icons.person_pin_circle,
                          color: Colors.blue,
                          size: 36,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
          Positioned(
            right: 16,
            bottom: 16,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FloatingActionButton.small(
                  heroTag: 'zoom_in',
                  tooltip: 'Zoom in',
                  onPressed: () =>
                      _map.move(_map.camera.center, _map.camera.zoom + 1.0),
                  child: const Icon(Icons.add),
                ),
                const SizedBox(height: 8),
                FloatingActionButton.small(
                  heroTag: 'zoom_out',
                  tooltip: 'Zoom out',
                  onPressed: () =>
                      _map.move(_map.camera.center, _map.camera.zoom - 1.0),
                  child: const Icon(Icons.remove),
                ),
                const SizedBox(height: 8),
                FloatingActionButton.small(
                  heroTag: 'back_fcsit',
                  tooltip: 'Back to FCSIT',
                  onPressed: () => _map.move(_fcsit, _startZoom),
                  child: const Icon(Icons.school),
                ),
                const SizedBox(height: 8),
                FloatingActionButton(
                  heroTag: 'locate_me',
                  tooltip: 'Locate me',
                  onPressed: _locateMe,
                  child: const Icon(Icons.my_location),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
