import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class FullScreenMap extends StatelessWidget {
  final double lat;
  final double lon;

  const FullScreenMap({
    super.key,
    required this.lat,
    required this.lon, required String weatherApiKey,
  });

  @override
  Widget build(BuildContext context) {
    final openWeatherKey = dotenv.env['OPEN_WEATHER_API_KEY'];

    return Scaffold(
      appBar: AppBar(
        title: const Text("Weather Map"),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: FlutterMap(
        options: MapOptions(
          initialCenter: LatLng(lat, lon),
          initialZoom: 6, 
          minZoom: 2,
          maxZoom: 18,
        ),
        children: [
          // OpenWeatherMap tile layer
          TileLayer(
            urlTemplate:
                "https://tile.openweathermap.org/map/clouds_new/{z}/{x}/{y}.png?appid=$openWeatherKey",
            userAgentPackageName: 'com.example.skycast',
          ),

          // Marker at location
          MarkerLayer(
            markers: [
              Marker(
                width: 80,
                height: 80,
                point: LatLng(lat, lon),
                child: const Icon(
                  Icons.location_on,
                  color: Colors.red,
                  size: 40,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
