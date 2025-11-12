import 'package:flutter/material.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'weather_service.dart';
import 'cache_helper.dart';

void main() {
  runApp(const WeatherApp());
}

class WeatherApp extends StatelessWidget {
  const WeatherApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Weather Dashboard',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      home: const WeatherHomePage(),
    );
  }
}

class WeatherHomePage extends StatefulWidget {
  const WeatherHomePage({super.key});

  @override
  State<WeatherHomePage> createState() => _WeatherHomePageState();
}

class _WeatherHomePageState extends State<WeatherHomePage> {
  final TextEditingController _indexController = TextEditingController();

  double? lat;
  double? lon;
  bool loading = false;
  String? error;
  Map<String, dynamic>? weather;

  final service = WeatherService();
  final cache = CacheHelper();

  // Compute latitude/longitude from index
  void _computeCoords() {
    final index = _indexController.text.trim();
    if (index.isEmpty || index.length < 4) {
      lat = null;
      lon = null;
      setState(() {});
      return;
    }
    int firstTwo = int.tryParse(index.substring(0, 2)) ?? 0;
    int nextTwo = int.tryParse(index.substring(2, 4)) ?? 0;
    lat = 5 + (firstTwo / 10.0);
    lon = 79 + (nextTwo / 10.0);
    setState(() {});
  }

  // Fetch weather (online or cached)
  Future<void> _fetchWeather() async {
    final index = _indexController.text.trim();
    if (index.isEmpty || index.length < 4) {
      setState(() {
        error = 'Please enter a valid student index (at least 4 characters)';
      });
      return;
    }

    if (lat == null || lon == null) _computeCoords();

    setState(() {
      loading = true;
      error = null;
    });

    final connectivity = await Connectivity().checkConnectivity();
    bool online = connectivity != ConnectivityResult.none;

    try {
      if (online) {
        final result = await service.fetchWeather(lat!, lon!);
        await cache.saveWeather(result);
        result['cached'] = false;
        result['lastUpdate'] = DateTime.now().toString();
        setState(() => weather = result);
      } else {
        final cached = await cache.getCachedWeather();
        if (cached != null) {
          setState(() => weather = cached);
        } else {
          setState(() => error = 'No internet & no cached data available.');
        }
      }
    } catch (e) {
      setState(() => error = 'Failed to load weather data');
    } finally {
      setState(() => loading = false);
    }
  }

  @override
  void initState() {
    super.initState();
    // Do NOT compute coordinates on startup
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Personalized Weather Dashboard')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Student Index:', style: TextStyle(fontSize: 16)),
              TextField(
                controller: _indexController,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  hintText: 'Enter your student index (e.g., 224059P)',
                ),
                onChanged: (_) {
                  _computeCoords();
                  setState(() {
                    error = null; // clear previous errors
                  });
                },
              ),
              const SizedBox(height: 12),
              if (lat != null && lon != null)
                Text(
                  'Latitude: ${lat!.toStringAsFixed(2)}   Longitude: ${lon!.toStringAsFixed(2)}',
                  style: const TextStyle(fontSize: 16),
                ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: loading ? null : _fetchWeather,
                child: const Text('Fetch Weather'),
              ),
              const SizedBox(height: 16),
              if (loading) const Center(child: CircularProgressIndicator()),
              if (error != null)
                Text(error!,
                    style: const TextStyle(color: Colors.red, fontSize: 14)),
              if (weather != null && !loading) ...[
                const Divider(),
                Text('Temperature: ${weather!['temperature']} °C',
                    style: const TextStyle(fontSize: 18)),
                Text('Wind Speed: ${weather!['windspeed']} m/s',
                    style: const TextStyle(fontSize: 16)),
                Text('Weather Code: ${weather!['weathercode']}',
                    style: const TextStyle(fontSize: 16)),
                const SizedBox(height: 8),
                Text(
                  'Last Update: ${weather!['lastUpdate']}'
                      '${weather!['cached'] ? " (cached)" : ""}',
                  style: const TextStyle(fontSize: 13, color: Colors.grey),
                ),
                const SizedBox(height: 4),
                Text(
                  'URL: ${weather!['url']}',
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ]
            ],
          ),
        ),
      ),
    );
  }
}
