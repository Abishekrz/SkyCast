import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';

class ChartScreen extends StatelessWidget {
  final List<dynamic> forecastData;

  const ChartScreen({super.key, required this.forecastData});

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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Temperature Trend"),
        backgroundColor: Colors.blueGrey[900],
      ),
      body: Container(
        color: Colors.black87,
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Chart Title
            const Text(
              "5-Day Temperature Forecast",
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            
            // Temperature Chart
            Expanded(
              child: LineChart(
                LineChartData(
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: true,
                    horizontalInterval: 5,
                    verticalInterval: 1,
                    getDrawingHorizontalLine: (value) {
                      return FlLine(
                        color: Colors.grey[800],
                        strokeWidth: 1,
                      );
                    },
                    getDrawingVerticalLine: (value) {
                      return FlLine(
                        color: Colors.grey[800],
                        strokeWidth: 1,
                      );
                    },
                  ),
                  titlesData: FlTitlesData(
                    show: true,
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        interval: 5,
                        getTitlesWidget: (value, meta) {
                          return Text(
                            '${value.toInt()}°C',
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                            ),
                          );
                        },
                      ),
                    ),
                    rightTitles: AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    topTitles: AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, meta) {
                          int index = value.toInt();
                          if (index >= 0 && index < forecastData.length) {
                            String date = forecastData[index]["dt_txt"]
                                .split(" ")[0];
                            return Padding(
                              padding: const EdgeInsets.only(top: 8.0),
                              child: Text(
                                getDay(date),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            );
                          }
                          return const Text("");
                        },
                      ),
                    ),
                  ),
                  borderData: FlBorderData(
                    show: true,
                    border: Border.all(
                      color: Colors.grey[600]!,
                      width: 1,
                    ),
                  ),
                  minX: 0,
                  maxX: (forecastData.length - 1).toDouble(),
                  minY: _getMinTemperature() - 2,
                  maxY: _getMaxTemperature() + 2,
                  lineBarsData: [
                    LineChartBarData(
                      isCurved: true,
                      color: Colors.lightBlueAccent,
                      barWidth: 4,
                      isStrokeCapRound: true,
                      dotData: FlDotData(
                        show: true,
                        getDotPainter: (spot, percent, barData, index) {
                          return FlDotCirclePainter(
                            radius: 5,
                            color: Colors.lightBlueAccent,
                            strokeWidth: 2,
                            strokeColor: Colors.white,
                          );
                        },
                      ),
                      belowBarData: BarAreaData(show: false),
                      spots: forecastData.asMap().entries.map((entry) {
                        int index = entry.key;
                        double temp = entry.value["main"]["temp"].toDouble();
                        return FlSpot(index.toDouble(), temp);
                      }).toList(),
                    )
                  ],
                ),
              ),
            ),
            
            // Additional Info
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blueGrey[800],
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildInfoItem("Min", "${_getMinTemperature().toStringAsFixed(1)}°C"),
                  _buildInfoItem("Max", "${_getMaxTemperature().toStringAsFixed(1)}°C"),
                  _buildInfoItem("Avg", "${_getAverageTemperature().toStringAsFixed(1)}°C"),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoItem(String label, String value) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 12,
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  double _getMinTemperature() {
    double min = double.infinity;
    for (var data in forecastData) {
      double temp = data["main"]["temp"].toDouble();
      if (temp < min) min = temp;
    }
    return min;
  }

  double _getMaxTemperature() {
    double max = -double.infinity;
    for (var data in forecastData) {
      double temp = data["main"]["temp"].toDouble();
      if (temp > max) max = temp;
    }
    return max;
  }

  double _getAverageTemperature() {
    double sum = 0;
    for (var data in forecastData) {
      sum += data["main"]["temp"].toDouble();
    }
    return sum / forecastData.length;
  }
}