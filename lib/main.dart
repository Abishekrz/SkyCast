import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:geolocator/geolocator.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'allow_bad_cert.dart';
import 'forecast_screen.dart';
import 'dart:io';
import 'full_screen_map.dart';



void main() async {
  HttpOverrides.global = MyHttpOverrides();
  await dotenv.load(fileName: ".env");
  runApp(const SkyCastApp());
}

class SkyCastApp extends StatelessWidget {
  const SkyCastApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SkyCast',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        primaryColor: Colors.blue,
        scaffoldBackgroundColor: Colors.black,
        colorScheme:
            ColorScheme.fromSwatch().copyWith(secondary: Colors.blueAccent),
      ),
      home: const WeatherScreen(),
    );
  }
}

class WeatherScreen extends StatefulWidget {
  const WeatherScreen({super.key});

  @override
  State<WeatherScreen> createState() => _WeatherScreenState();
}

class _WeatherScreenState extends State<WeatherScreen> {
  String city = "Bangalore";
  String? apiKey;
  Map<String, dynamic>? weatherData;
  Map<String, dynamic>? aqiData;
  bool isLoading = true;
  String errorMessage = '';
  final TextEditingController _controller = TextEditingController();

  double? lat;
  double? lon;

  List<String> favoriteCities = [];

  @override
  void initState() {
    super.initState();
    apiKey = dotenv.env['OPEN_WEATHER_API_KEY'];
    if (apiKey == null || apiKey!.isEmpty) {
      setState(() {
        isLoading = false;
        errorMessage = 'API key not configured';
      });
      return;
    }
    fetchWeatherByLocation();
  }

  Future<void> fetchWeatherByCity() async {
    if (apiKey == null) return;

    setState(() {
      isLoading = true;
      errorMessage = '';
    });

    try {
      final url = Uri.parse(
          "https://api.openweathermap.org/data/2.5/weather?q=$city&appid=$apiKey&units=metric");

      final response = await http.get(url).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          weatherData = data;
          lat = data["coord"]["lat"];
          lon = data["coord"]["lon"];
          isLoading = false;
        });
        await fetchAirQuality();
      } else if (response.statusCode == 401) {
        setState(() {
          isLoading = false;
          errorMessage = 'Invalid API key. Please check your configuration.';
        });
      } else if (response.statusCode == 404) {
        setState(() {
          isLoading = false;
          errorMessage = 'City not found. Please check the city name.';
        });
      } else {
        setState(() {
          isLoading = false;
          errorMessage =
              'Failed to load weather data. Status code: ${response.statusCode}';
        });
      }
    } catch (e) {
      setState(() {
        isLoading = false;
        errorMessage = 'Network error: ${e.toString()}';
      });
    }
  }

  Future<void> fetchWeatherByLocation() async {
    if (apiKey == null) return;

    setState(() {
      isLoading = true;
      errorMessage = '';
    });

    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        setState(() {
          isLoading = false;
          errorMessage =
              'Location services are disabled. Please enable them to use this feature.';
        });
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          setState(() {
            isLoading = false;
            errorMessage = 'Location permissions are denied.';
          });
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        setState(() {
          isLoading = false;
          errorMessage =
              'Location permissions are permanently denied. Please enable them in app settings.';
        });
        return;
      }

      Position position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high);

      lat = position.latitude;
      lon = position.longitude;

      final url = Uri.parse(
          "https://api.openweathermap.org/data/2.5/weather?lat=$lat&lon=$lon&appid=$apiKey&units=metric");

      final response = await http.get(url).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          weatherData = data;
          city = data['name'];
          isLoading = false;
        });
        await fetchAirQuality();
      } else {
        setState(() {
          isLoading = false;
          errorMessage =
              'Failed to load weather data. Status code: ${response.statusCode}';
        });
      }
    } catch (e) {
      setState(() {
        isLoading = false;
        errorMessage = 'Error getting location: ${e.toString()}';
      });
    }
  }

  Future<void> fetchAirQuality() async {
    if (lat == null || lon == null || apiKey == null) return;

    try {
      final url = Uri.parse(
          "https://api.openweathermap.org/data/2.5/air_pollution?lat=$lat&lon=$lon&appid=$apiKey");

      final response = await http.get(url).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          aqiData = data["list"][0];
        });
      }
    } catch (e) {
      print('Failed to fetch AQI: ${e.toString()}');
    }
  }

  String getAqiLabel(int aqi) {
    switch (aqi) {
      case 1:
        return "Good";
      case 2:
        return "Fair";
      case 3:
        return "Moderate";
      case 4:
        return "Poor";
      case 5:
        return "Very Poor";
      default:
        return "Unknown";
    }
  }

  Color getAqiColor(int aqi) {
    switch (aqi) {
      case 1:
        return Colors.green;
      case 2:
        return Colors.lightGreen;
      case 3:
        return Colors.yellow;
      case 4:
        return Colors.orange;
      case 5:
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("SkyCast"),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              if (lat != null && lon != null) {
                fetchWeatherByLocation();
              } else {
                fetchWeatherByCity();
              }
            },
          )
        ],
      ),
      drawer: Drawer(
        child: ListView(
          children: [
            const DrawerHeader(
              decoration: BoxDecoration(color: Colors.blueGrey),
              child: Text(
                "Favorite Cities",
                style: TextStyle(color: Colors.white, fontSize: 20),
              ),
            ),
            if (favoriteCities.isEmpty)
              const Padding(
                padding: EdgeInsets.all(16.0),
                child: Text("No favorite cities yet. Add some using the star icon."),
              )
            else
              ...favoriteCities.map((favCity) => ListTile(
                    title: Text(favCity),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete, size: 20),
                      onPressed: () {
                        setState(() {
                          favoriteCities.remove(favCity);
                        });
                      },
                    ),
                    onTap: () {
                      setState(() {
                        city = favCity;
                      });
                      Navigator.pop(context);
                      fetchWeatherByCity();
                    },
                  )),
          ],
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            // 🔍 Search + Favorite
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    decoration: InputDecoration(
                      hintText: "Enter city",
                      hintStyle: const TextStyle(color: Colors.white54),
                      filled: true,
                      fillColor: const Color.fromARGB(255, 0, 0, 0),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color.fromARGB(255, 255, 255, 255))
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color.fromARGB(255, 255, 255, 255), width: 2), // border color when focused
                      ),
                      suffixIcon: IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () => _controller.clear(),
                      ),
                    ),
                    style: const TextStyle(color: Color.fromARGB(255, 255, 255, 255)),
                    onSubmitted: (value) {
                      setState(() {
                        city = value.trim();
                      });
                      fetchWeatherByCity();
                    },
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: () {
                    setState(() {
                      city = _controller.text.trim();
                    });
                    fetchWeatherByCity();
                  },
                  child: const Text("Search"),
                ),
                IconButton(
                  icon: Icon(
                    favoriteCities.contains(city) ? Icons.star : Icons.star_border,
                    color: Colors.yellow,
                  ),
                  onPressed: () {
                    if (city.isNotEmpty) {
                      setState(() {
                        if (favoriteCities.contains(city)) {
                          favoriteCities.remove(city);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text("$city removed from favorites")),
                          );
                        } else {
                          favoriteCities.add(city);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text("$city added to favorites")),
                          );
                        }
                      });
                    }
                  },
                ),
              ],
            ),

            const SizedBox(height: 10),

            // 📍 GPS button
            ElevatedButton.icon(
              onPressed: fetchWeatherByLocation,
              icon: const Icon(Icons.my_location),
              label: const Text("Use My Location"),
            ),

            if (errorMessage.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Text(
                  errorMessage,
                  style: const TextStyle(color: Colors.red, fontSize: 16),
                  textAlign: TextAlign.center,
                ),
              ),

            const SizedBox(height: 20),

            // 🌤 Weather display
            Expanded(
              child: Center(
                child: isLoading
                    ? const CircularProgressIndicator()
                    : weatherData == null
                        ? const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.cloud_off, size: 64, color: Colors.grey),
                              SizedBox(height: 16),
                              Text("No weather data available",
                                  style: TextStyle(color: Colors.grey, fontSize: 18)),
                            ],
                          )
                        : SingleChildScrollView(
                            child: Column(
                              children: [
                                Card(
                                  color: Colors.black.withOpacity(0.4),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  elevation: 6,
                                  margin: const EdgeInsets.all(16),
                                  child: Padding(
                                    padding: const EdgeInsets.all(20),
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Text(
                                          "${weatherData!['name']}",
                                          style: const TextStyle(
                                              fontSize: 30,
                                              fontWeight: FontWeight.bold,
                                              color: Colors.white),
                                        ),
                                        const SizedBox(height: 10),
                                        if (weatherData!['weather'] != null)
                                          Image.network(
                                            "http://openweathermap.org/img/wn/${weatherData!['weather'][0]['icon']}@2x.png",
                                            width: 100,
                                            height: 100,
                                          ),
                                        Text(
                                          "${weatherData!['main']['temp']?.round()} °C",
                                          style: const TextStyle(
                                              fontSize: 48,
                                              fontWeight: FontWeight.bold,
                                              color: Colors.lightBlueAccent),
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          weatherData!['weather'][0]['description']
                                              .toString()
                                              .split(" ")
                                              .map((str) =>
                                                  str[0].toUpperCase() +
                                                  str.substring(1))
                                              .join(" "),
                                          style: const TextStyle(
                                              fontSize: 20, color: Colors.white70),
                                        ),
                                        const SizedBox(height: 20),

                                        Wrap(
                                          spacing: 20,
                                          runSpacing: 20,
                                          alignment: WrapAlignment.spaceEvenly,
                                          children: [
                                            Column(
                                              children: [
                                                const Icon(Icons.water_drop,
                                                    color: Colors.blueAccent),
                                                Text(
                                                  "${weatherData!['main']['humidity']}%",
                                                  style: const TextStyle(
                                                      color: Colors.white, fontSize: 16),
                                                ),
                                                const Text("Humidity",
                                                    style: TextStyle(
                                                        color: Colors.white70,
                                                        fontSize: 12)),
                                              ],
                                            ),
                                            Column(
                                              children: [
                                                const Icon(Icons.air,
                                                    color: Colors.lightGreen),
                                                Text(
                                                  "${weatherData!['wind']['speed']} m/s",
                                                  style: const TextStyle(
                                                      color: Colors.white, fontSize: 16),
                                                ),
                                                const Text("Wind",
                                                    style: TextStyle(
                                                        color: Colors.white70,
                                                        fontSize: 12)),
                                              ],
                                            ),
                                            Column(
                                              children: [
                                                const Icon(Icons.speed,
                                                    color: Colors.orange),
                                                Text(
                                                  "${weatherData!['main']['pressure']} hPa",
                                                  style: const TextStyle(
                                                      color: Colors.white, fontSize: 16),
                                                ),
                                                const Text("Pressure",
                                                    style: TextStyle(
                                                        color: Colors.white70,
                                                        fontSize: 12)),
                                              ],
                                            ),
                                            if (aqiData != null)
                                              Column(
                                                children: [
                                                  Icon(Icons.air,
                                                      color: getAqiColor(
                                                          aqiData!['main']['aqi'])),
                                                  Text(
                                                    "AQI: ${aqiData!['main']['aqi']}",
                                                    style: TextStyle(
                                                        color: getAqiColor(
                                                            aqiData!['main']['aqi']),
                                                        fontSize: 16),
                                                  ),
                                                  Text(
                                                    getAqiLabel(aqiData!['main']['aqi']),
                                                    style: TextStyle(
                                                        color: getAqiColor(
                                                            aqiData!['main']['aqi']),
                                                        fontSize: 12),
                                                  ),
                                                ],
                                              ),
                                          ],
                                        ),

                                        const SizedBox(height: 20),

                                        // 📅 Forecast button
                                        ElevatedButton(
                                          onPressed: () {
                                            if (lat != null && lon != null) {
                                              Navigator.push(
                                                context,
                                                MaterialPageRoute(
                                                  builder: (context) => ForecastScreen(
                                                    lat: lat!,
                                                    lon: lon!,
                                                    apiKey: apiKey!,
                                                  ),
                                                ),
                                              );
                                            }
                                          },
                                          child: const Text("5-Day Forecast"),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),

                                // 🗺️ Weather Map (MapTiler)
                                ElevatedButton.icon(
                                  onPressed: () {
                                    if (lat != null && lon != null) {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) => FullScreenMap(
                                            lat: lat!,
                                            lon: lon!,
                                            weatherApiKey: apiKey!,
                                          ),
                                        ),
                                      );
                                    }
                                  },
                                  icon: const Icon(Icons.map),
                                  label: const Text("Open Map"),
                                ),
                              ],
                            ),
                          ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
