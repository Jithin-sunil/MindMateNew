import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:mindmate_patient/main.dart';

class PatientMapScreen extends StatefulWidget {
  const PatientMapScreen({super.key});

  @override
  State<PatientMapScreen> createState() => _PatientMapScreenState();
}

class _PatientMapScreenState extends State<PatientMapScreen> {
  Position? _currentPosition;
  Map<String, dynamic>? _patientProfile;
  final MapController _mapController = MapController();

  @override
  void initState() {
    super.initState();
    _initMap();
  }

  Future<void> _initMap() async {
    _currentPosition = await Geolocator.getCurrentPosition();
    final user = supabase.auth.currentUser;
    if (user != null) {
      final data = await supabase
          .from('tbl_patient')
          .select()
          .eq('id', user.id)
          .maybeSingle();
      if (mounted) setState(() => _patientProfile = data);
    }
  }

  @override
  Widget build(BuildContext context) {
    LatLng? userLoc = _currentPosition != null
        ? LatLng(_currentPosition!.latitude, _currentPosition!.longitude)
        : null;

    LatLng? safeZoneLoc =
        (_patientProfile != null && _patientProfile!['safe_zone_lat'] != null)
        ? LatLng(
            _patientProfile!['safe_zone_lat'],
            _patientProfile!['safe_zone_lng'],
          )
        : null;

    double radius = (_patientProfile?['safe_zone_radius'] ?? 100).toDouble();

    return Scaffold(
      appBar: AppBar(
        title: const Text("My Location"),
        backgroundColor: Colors.teal,
      ),
      body: userLoc == null
          ? const Center(child: CircularProgressIndicator())
          : FlutterMap(
              mapController: _mapController,
              options: MapOptions(initialCenter: userLoc, initialZoom: 15),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                ),
                if (safeZoneLoc != null)
                  CircleLayer(
                    circles: [
                      CircleMarker(
                        point: safeZoneLoc,
                        color: Colors.teal.withOpacity(0.3),
                        borderStrokeWidth: 2,
                        borderColor: Colors.teal,
                        useRadiusInMeter: true,
                        radius: radius,
                      ),
                    ],
                  ),
                MarkerLayer(
                  markers: [
                    Marker(
                      point: userLoc,
                      width: 50,
                      height: 50,
                      child: const Icon(
                        Icons.person_pin_circle,
                        color: Colors.blue,
                        size: 40,
                      ),
                    ),
                    if (safeZoneLoc != null)
                      Marker(
                        point: safeZoneLoc,
                        width: 50,
                        height: 50,
                        child: const Icon(
                          Icons.home,
                          color: Colors.red,
                          size: 40,
                        ),
                      ),
                  ],
                ),
              ],
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          if (userLoc != null) _mapController.move(userLoc, 15);
        },
        child: const Icon(Icons.my_location),
      ),
    );
  }
}
