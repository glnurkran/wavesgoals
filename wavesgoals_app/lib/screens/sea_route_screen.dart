import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'dart:math' show cos, sqrt, asin;

class SeaRouteScreen extends StatefulWidget {
  const SeaRouteScreen({super.key});

  @override
  State<SeaRouteScreen> createState() => _SeaRouteScreenState();
}

class _SeaRouteScreenState extends State<SeaRouteScreen> {
  // Harita kontrolcüsü
  GoogleMapController? _mapController;

  // Sabit Liman Koordinatları
  static const LatLng _istanbulPort = LatLng(40.992, 28.985);
  static const LatLng _rotterdamPort = LatLng(51.948, 4.145);

  // Mesafe Hesaplama: Haversine Formülü -> Deniz Mili (nm)
  double _calculateDistance(LatLng p1, LatLng p2) {
    const double p = 0.017453292519943295; // Math.PI / 180
    final double a = 0.5 - cos((p2.latitude - p1.latitude) * p) / 2 +
        cos(p1.latitude * p) * cos(p2.latitude * p) *
            (1 - cos((p2.longitude - p1.longitude) * p)) / 2;
    final double km = 12742 * asin(sqrt(a));
    return km * 0.539957; // Kilometreyi Deniz Miline çevirir
  }

  // Haritayı her iki noktayı da görecek şekilde odaklama
  void _zoomToFit() {
    if (_mapController == null) return;
    
    LatLngBounds bounds = LatLngBounds(
      southwest: const LatLng(40.0, 4.0), // Rotterdam'ın batısı, İstanbul'un güneyi
      northeast: const LatLng(52.5, 30.0), // Rotterdam'ın kuzeyi, İstanbul'un doğusu
    );
    
    _mapController!.animateCamera(CameraUpdate.newLatLngBounds(bounds, 70));
  }

  @override
  Widget build(BuildContext context) {
    final double nmDistance = _calculateDistance(_istanbulPort, _rotterdamPort);

    return Scaffold(
      appBar: AppBar(
        title: const Text("Premium Sea Route", 
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF0D1B2A),
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      // BODY kısmını boyutlandırma hatasını gidermek için SizedBox ile güncelledik
      body: SizedBox(
        height: MediaQuery.of(context).size.height,
        width: MediaQuery.of(context).size.width,
        child: Stack(
          children: [
            // 1. GOOGLE MAPS WIDGET
            GoogleMap(
              initialCameraPosition: const CameraPosition(
                target: _istanbulPort,
                zoom: 4,
              ),
              onMapCreated: (GoogleMapController controller) {
                _mapController = controller;
                // Harita oluşturulduktan kısa süre sonra odaklanma yap
                Future.delayed(const Duration(milliseconds: 500), () => _zoomToFit());
              },
              markers: {
                Marker(
                  markerId: const MarkerId("origin"),
                  position: _istanbulPort,
                  infoWindow: const InfoWindow(title: "İstanbul Limanı"),
                  icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueCyan),
                ),
                Marker(
                  markerId: const MarkerId("destination"),
                  position: _rotterdamPort,
                  infoWindow: const InfoWindow(title: "Rotterdam Limanı"),
                  icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
                ),
              },
              polylines: {
                Polyline(
                  polylineId: const PolylineId("sea_path"),
                  points: const [_istanbulPort, _rotterdamPort],
                  color: Colors.blueAccent,
                  width: 5,
                  geodesic: true, // Dünyanın eğriliğini hesaba katar
                ),
              },
              mapType: MapType.normal,
              myLocationButtonEnabled: false,
              zoomControlsEnabled: true,
            ),
            
            // 2. ALT BİLGİ PANELİ
            Positioned(
              bottom: 40,
              left: 20,
              right: 20,
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: const Color(0xFF0D1B2A).withOpacity(0.9),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.blueAccent.withOpacity(0.5), width: 1),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 5))
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text("DENİZ ROTASI ANALİZİ", 
                      style: TextStyle(color: Colors.blueAccent, letterSpacing: 1.2, fontSize: 12, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 15),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _buildPortInfo("Kalkış", "İstanbul"),
                        const Icon(Icons.directions_boat, color: Colors.white24, size: 28),
                        _buildPortInfo("Varış", "Rotterdam"),
                      ],
                    ),
                    const Divider(color: Colors.white10, height: 30),
                    Text(
                      "${nmDistance.toStringAsFixed(1)} nm",
                      style: const TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.bold),
                    ),
                    const Text("Toplam Tahmini Mesafe", style: TextStyle(color: Colors.white60, fontSize: 11)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Bilgi paneli için yardımcı widget
  Widget _buildPortInfo(String label, String city) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Colors.white60, fontSize: 10)),
        Text(city, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
      ],
    );
  }
}