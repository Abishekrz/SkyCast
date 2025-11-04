import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'chart_screen.dart';

class ForecastScreen extends StatefulWidget {
  final double lat;
  final double lon;
  final String apiKey;

  const ForecastScreen({
    super.key,
    required this.lat,
    required this.lon,
    required this.apiKey,
  });

  @override
  State<ForecastScreen> createState() => _ForecastScreenState();
}

class _ForecastScreenState extends State<ForecastScreen> {
  List<dynamic> forecastData = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchForecast();
  }

  Future<void> fetchForecast() async {
    final url = Uri.parse(
        "https://api.openweathermap.org/data/2.5/forecast?lat=${widget.lat}&lon=${widget.lon}&appid=${widget.apiKey}&units=metric");

    final response = await http.get(url);

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);

      // pick one forecast per day at 12:00:00
      Map<String, dynamic> dailyMap = {};
      for (var item in data["list"]) {
        String date = item["dt_txt"].split(" ")[0];
        String time = item["dt_txt"].split(" ")[1];
        if (time == "12:00:00") {
          dailyMap[date] = item;
        }
      }

      setState(() {
        forecastData = dailyMap.values.toList();
        isLoading = false;
      });
    } else {
      setState(() {
        isLoading = false;
      });
    }
  }

  String getDay(String dateString) {
    final date = DateTime.parse(dateString);
    return [
      "Sun",
      "Mon",
      "Tue",
      "Wed",
      "Thu",
      "Fri",
      "Sat"
    ][date.weekday % 7];
  }

  void _navigateToChartScreen() {
    if (forecastData.isNotEmpty) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ChartScreen(forecastData: forecastData),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("5-Day Forecast"),
        actions: [
          IconButton(
            icon: const Icon(Icons.show_chart),
            onPressed: _navigateToChartScreen,
            tooltip: 'View Temperature Chart',
          ),
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : forecastData.isEmpty
              ? const Center(
                  child: Text(
                    "Error loading forecast",
                    style: TextStyle(color: Colors.red, fontSize: 18),
                  ),
                )
              : ListView.builder(
                  itemCount: forecastData.length,
                  itemBuilder: (context, index) {
                    final dayData = forecastData[index];
                    final date = dayData["dt_txt"].split(" ")[0];
                    final temp = dayData["main"]["temp"].toStringAsFixed(0);
                    final min = dayData["main"]["temp_min"].toStringAsFixed(0);
                    final max = dayData["main"]["temp_max"].toStringAsFixed(0);
                    final desc = dayData["weather"][0]["description"];
                    final icon = dayData["weather"][0]["icon"];

                    return Card(
                      color: Colors.black54,
                      margin: const EdgeInsets.symmetric(
                          vertical: 8, horizontal: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(12.0),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            // Left side: icon + day + description
                            Row(
                              children: [
                                Image.network(
                                  "http://openweathermap.org/img/wn/$icon@2x.png",
                                  width: 50,
                                  height: 50,
                                ),
                                const SizedBox(width: 12),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      getDay(date),
                                      style: const TextStyle(
                                          fontSize: 20,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.white),
                                    ),
                                    Text(
                                      desc,
                                      style: const TextStyle(
                                          fontSize: 16,
                                          color: Colors.white70),
                                    ),
                                  ],
                                ),
                              ],
                            ),

                            // Right side: temperatures
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  "$temp°C",
                                  style: const TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.lightBlueAccent),
                                ),
                                Text(
                                  "Min: $min°C / Max: $max°C",
                                  style: const TextStyle(
                                      fontSize: 12, color: Colors.white70),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
      floatingActionButton: forecastData.isNotEmpty
          ? FloatingActionButton(
              onPressed: _navigateToChartScreen,
              child: const Icon(Icons.show_chart),
              tooltip: 'View Temperature Chart',
            )
          : null,
    );
  }
}
