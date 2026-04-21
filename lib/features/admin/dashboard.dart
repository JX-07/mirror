import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:kakitravel/core/services/supabase_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class Dashboard extends StatefulWidget {
  const Dashboard({super.key});

  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> {
  int _totalUsers = 0;
  int _totalDestinations = 0;
  bool _isLoading = true;

  bool _isPeakSeasonMonthMode = true;
  bool _isVisitedLocationsMonthMode = false;

  String _userGrowth = "0%";
  String _destGrowth = "0%";

  List<Map<String, dynamic>> _rawVisits = [];
  List<Map<String, dynamic>> _topVisitedList = [];

  List<int> _monthlyTrips = List.filled(12, 0);
  List<int> _dailyTrips = [];
  List<DateTime> _allTrips = [];
  DateTime _focusedDate = DateTime.now();

  static const _monthNames = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December'
  ];

  @override
  void initState() {
    super.initState();
    _fetchStats();
  }

  Future<void> _fetchStats() async {
    try {
      final now = DateTime.now();
      final startOfMonth = DateTime(now.year, now.month, 1).toIso8601String();

      // Fetch Total Users
      final userCount = await SupabaseService.client
          .from('user')
          .count(CountOption.exact);

      // Fetch Users created this month for growth calculatoin
      final newUsersCount = await SupabaseService.client
          .from('user')
          .count(CountOption.exact)
          .gte('created_at', startOfMonth);

      // Fetch Total Destinations
      final locationCount = await SupabaseService.client
          .from('locations')
          .count(CountOption.exact);

      final tripResponse = await SupabaseService.client
          .from('trip')
          .select('trip_date');

      final List<dynamic> rawTrips = tripResponse as List<dynamic>;
      _allTrips = rawTrips.map((t) => DateTime.parse(t['trip_date'] as String)).toList();
      
      _updateChartData();

      // Fetch Raw Visits for bar chart
      final visitsResponse = await SupabaseService.client
          .from('trip_place')
          .select('locations:location(location_name), trip_day:trip_day(trip:trip(id, trip_date))')
          .not('location', 'is', null);
      
      final List<dynamic> visitsData = visitsResponse as List<dynamic>;
      _rawVisits = visitsData.where((v) => v['locations'] != null && v['trip_day'] != null && v['trip_day']['trip'] != null).map((v) {
        return {
          'name': v['locations']['location_name'],
          'date': DateTime.parse(v['trip_day']['trip']['trip_date']),
          'trip_id': v['trip_day']['trip']['id'],
        };
      }).toList();

      _updateVisitedChartData();

      if (mounted) {
        setState(() {
          _totalUsers = userCount;
          _totalDestinations = locationCount;

          // Calculate User Growth %
          if (userCount > newUsersCount && (userCount - newUsersCount) > 0) {
            double growth = (newUsersCount / (userCount - newUsersCount)) * 100;
            _userGrowth = "${growth >= 0 ? '+' : ''}${growth.toStringAsFixed(1)}%";
          } else if (userCount > 0 && newUsersCount == userCount) {
             _userGrowth = "+100%"; 
          }

          _destGrowth = "+0%"; 

          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error fetching stats: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _updateVisitedChartData() {
    final now = DateTime.now();
    final currentYear = now.year;
    final currentMonth = now.month;

    Map<String, Set<int>> locationTrips = {};

    for (var visit in _rawVisits) {
      final DateTime date = visit['date'];
      final String name = visit['name'] ?? 'Unknown';
      final int tripId = visit['trip_id'];

      bool include = false;
      if (_isVisitedLocationsMonthMode) {
        if (date.year == currentYear && date.month == currentMonth) {
          include = true;
        }
      } else {
        if (date.year == currentYear) {
          include = true;
        }
      }

      if (include) {
        locationTrips.putIfAbsent(name, () => {}).add(tripId);
      }
    }

    final sortedList = locationTrips.entries
        .map((e) => {'name': e.key, 'count': e.value.length})
        .toList()
      ..sort((a, b) => (b['count'] as int).compareTo(a['count'] as int));

    if (mounted) {
      setState(() {
        _topVisitedList = sortedList.take(5).toList();
      });
    }
  }

  void _updateChartData() {
    final currentYear = _focusedDate.year;
    final currentMonth = _focusedDate.month;
    final daysInCurrentMonth = DateTime(currentYear, currentMonth + 1, 0).day;
    
    List<int> monthly = List.filled(12, 0);
    List<int> daily = List.filled(daysInCurrentMonth, 0);
    
    for (var date in _allTrips) {
      // Categorize for Focused Year (by Month)
      if (date.year == currentYear) {
        monthly[date.month - 1]++;
        
        // Categorize for Focused Month (by Day)
        if (date.month == currentMonth) {
          daily[date.day - 1]++;
        }
      }
    }

    if (mounted) {
      setState(() {
        _monthlyTrips = monthly;
        _dailyTrips = daily;
      });
    }
  }
 
  void _previousPeriod() {
    setState(() {
      if (_isPeakSeasonMonthMode) {
        _focusedDate = DateTime(_focusedDate.year, _focusedDate.month - 1);
      } else {
        _focusedDate = DateTime(_focusedDate.year - 1, _focusedDate.month);
      }
      _updateChartData();
    });
  }

  void _nextPeriod() {
    setState(() {
      if (_isPeakSeasonMonthMode) {
        _focusedDate = DateTime(_focusedDate.year, _focusedDate.month + 1);
      } else {
        _focusedDate = DateTime(_focusedDate.year + 1, _focusedDate.month);
      }
      _updateChartData();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          spacing: 32,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  spacing: 10,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Dashboard Overview",
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            color: Colors.black87,
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    Text(
                      "Welcome Back!",
                      style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                            color: Colors.black.withAlpha(100),
                          ),
                    ),
                  ],
                ),
              ],
            ),
            Column(
              spacing: 16,
              children: [
                Column(
                  spacing: 24,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildPeakSeasonsChart(),
                    _buildVisitedLocationsChart(),
                  ],
                ),
                _buildStatCard(
                  title: 'Total Users',
                  value: _isLoading ? '...' : _totalUsers.toString(),
                  percentage: _userGrowth,
                  period: 'this month',
                  icon: Icons.people_rounded,
                  iconColor: const Color(0xFF1E40AF),
                  iconBgColor: const Color(0xFFDBEAFE),
                ),
                _buildStatCard(
                  title: 'Total Destinations',
                  value: _isLoading ? '...' : _totalDestinations.toString(),
                  percentage: _destGrowth,
                  period: 'this month',
                  icon: Icons.location_on_rounded,
                  iconColor: const Color(0xFF92400E),
                  iconBgColor: const Color(0xFFFEF3C7),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard({
    required String title,
    required String value,
    required String percentage,
    required String period,
    required IconData icon,
    required Color iconColor,
    required Color iconBgColor,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(5),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        spacing: 20,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  spacing: 4,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      value,
                      style: Theme.of(context).textTheme.titleMedium,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      title,
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                  ],
                ),
              ),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: iconBgColor,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: iconColor, size: 28),
                ),
              ],
            ),
          Row(
            spacing: 4,
            children: [
              Flexible(
                child: Text(
                  percentage,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.secondary,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(
                period,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: Colors.grey.withAlpha(200),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPeakSeasonsChart() {
    final maxTrips = (_isPeakSeasonMonthMode
            ? (_dailyTrips.isEmpty ? 0 : _dailyTrips.reduce((a, b) => a > b ? a : b))
            : (_monthlyTrips.isEmpty ? 0 : _monthlyTrips.reduce((a, b) => a > b ? a : b)))
        .toDouble();
    final axisInterval = (maxTrips / 5).clamp(1.0, 1000.0);

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(5),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        spacing: 32,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            spacing: 16,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                spacing: 4,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                   const Text(
                    "Traveling Peak Seasons",
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                   Text(
                    _isPeakSeasonMonthMode 
                        ? "${_monthNames[_focusedDate.month - 1]} ${_focusedDate.year}" 
                        : "Year ${_focusedDate.year}",
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
              _buildToggle(
                isMonth: _isPeakSeasonMonthMode,
                onToggle: (val) {
                  setState(() => _isPeakSeasonMonthMode = val);
                },
              ),
            ],
          ),
          // Swipe left/right to switch the period for traveling peak graph
          GestureDetector(
            onHorizontalDragEnd: (details) {
              if (details.primaryVelocity! > 0) {
                // Swipe to right
                _previousPeriod();
              } else if (details.primaryVelocity! < 0) {
                // Swipe to left
                _nextPeriod();
              }
            },
            child: SizedBox(
              height: 300,
              child: LineChart(
                LineChartData(
                  lineTouchData: LineTouchData(
                    touchTooltipData: LineTouchTooltipData(
                      getTooltipColor: (spot) => Colors.white,
                      tooltipPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      tooltipBorder: const BorderSide(color: Color(0xFFE2E8F0)),
                      getTooltipItems: (List<LineBarSpot> touchedBarSpots) {
                        return touchedBarSpots.map((barSpot) {
                          String dateText = "";
                          if (_isPeakSeasonMonthMode) {
                            final day = barSpot.x.toInt() + 1;
                            dateText = "$day ${_monthNames[_focusedDate.month - 1]} ${_focusedDate.year}";
                          } else {
                            final month = _monthNames[barSpot.x.toInt()];
                            dateText = "$month ${_focusedDate.year}";
                          }
                          
                          return LineTooltipItem(
                            "$dateText\n",
                            const TextStyle(
                              color: Color(0xFF64748B),
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                            children: [
                              TextSpan(
                                text: "${barSpot.y.toInt()} Trips",
                                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                      color: Theme.of(context).colorScheme.primary,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                    ),
                              ),
                            ],
                            textAlign: TextAlign.center,
                          );
                        }).toList();
                      },
                    ),
                  ),
                  minX: 0,
                  maxX: _isPeakSeasonMonthMode 
                      ? (_dailyTrips.length - 1).toDouble() 
                      : 11,
                  minY: 0,
                  maxY: (maxTrips * 1.2) < 5 ? 5 : maxTrips * 1.2,
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: true,
                  horizontalInterval: axisInterval,
                  verticalInterval: _isPeakSeasonMonthMode ? 5 : 1,
                  getDrawingHorizontalLine: (value) => const FlLine(
                    color: Color(0xFFF1F5F9),
                    strokeWidth: 1,
                  ),
                  getDrawingVerticalLine: (value) => const FlLine(
                    color: Color(0xFFF1F5F9),
                    strokeWidth: 1,
                  ),
                ),
                titlesData: FlTitlesData(
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 40,
                      interval: axisInterval,
                      getTitlesWidget: (value, meta) {
                        return Text(value.toInt().toString(),
                            style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 12));
                      },
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval: 1,
                      getTitlesWidget: (value, meta) {
                        if (_isPeakSeasonMonthMode) {
                          // Day labels (x-axis)
                          final day = value.toInt() + 1;
                          if (day % 5 == 0) {
                            return Padding(
                              padding: const EdgeInsets.only(top: 8.0),
                              child: Text(day.toString(),
                                  style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 12)),
                            );
                          }
                        } else {
                          // Month labels (x-axis)
                          const shortMonths = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
                          if (value.toInt() >= 0 && value.toInt() < shortMonths.length) {
                            return Padding(
                              padding: const EdgeInsets.only(top: 8.0),
                              child: Text(shortMonths[value.toInt()],
                                  style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 12)),
                            );
                          }
                        }
                        return const SizedBox();
                      },
                    ),
                  ),
                ),
                borderData: FlBorderData(
                  show: true,
                  border: const Border(
                    bottom: BorderSide(color: Color(0xFFE2E8F0)),
                    left: BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                ),
                lineBarsData: [
                  LineChartBarData(
                    spots: _isPeakSeasonMonthMode
                        ? List.generate(
                            _dailyTrips.length,
                            (i) => FlSpot(i.toDouble(), _dailyTrips[i].toDouble()),
                          )
                        : List.generate(
                            12,
                            (i) => FlSpot(i.toDouble(), _monthlyTrips[i].toDouble()),
                          ),
                    isCurved: true,
                    preventCurveOverShooting: true,
                    color: const Color(0xFF059669),
                    barWidth: 3,
                    dotData: FlDotData(
                      show: true,
                      checkToShowDot: (spot, barData) {
                        if (_isPeakSeasonMonthMode) {
                          final day = (spot.x + 1).toInt();
                          return day % 5 == 0;
                        }
                        return true;
                      },
                    ),
                    belowBarData: BarAreaData(
                      show: true,
                      gradient: LinearGradient(
                        colors: [
                          const Color(0xFF059669).withAlpha(60),
                          const Color(0xFF059669).withAlpha(10),
                        ],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        ],
      ),
    );
  }

  Widget _buildVisitedLocationsChart() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(5),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        spacing: 32,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            spacing: 16,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                spacing: 4,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                   const Text(
                    "Recent Most Visited Locations",
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                  Text(
                    _isVisitedLocationsMonthMode ? "Current Month" : "${DateTime.now().year}",
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
              _buildToggle(
                isMonth: _isVisitedLocationsMonthMode,
                onToggle: (val) {
                  setState(() => _isVisitedLocationsMonthMode = val);
                  _updateVisitedChartData();
                },
              ),
            ],
          ),
          SizedBox(
            height: 300,
            child: BarChart(
              BarChartData(
                maxY: (_topVisitedList.isEmpty 
                    ? 0.0 
                    : _topVisitedList.map((e) => (e['count'] as int).toDouble()).reduce((a, b) => a > b ? a : b)) < 5 ? 5 : null,
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: 1,
                  getDrawingHorizontalLine: (value) => const FlLine(
                    color: Color(0xFFF1F5F9),
                    strokeWidth: 1,
                  ),
                ),
                titlesData: FlTitlesData(
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 40,
                      getTitlesWidget: (value, meta) {
                        if (value == value.toInt().toDouble()) {
                           return Text(value.toInt().toString(),
                              style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 12));
                        }
                        return const SizedBox();
                      },
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval: 1,
                      getTitlesWidget: (value, meta) {
                        if (value.toInt() >= 0 && value.toInt() < _topVisitedList.length) {
                          return Padding(
                            padding: const EdgeInsets.only(top: 8.0),
                            child: SizedBox(
                              width: 60,
                              child: Text(
                                _topVisitedList[value.toInt()]['name'],
                                style: const TextStyle(color: Color(0xFF64748B), fontSize: 10),
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          );
                        }
                        return const SizedBox();
                      },
                    ),
                  ),
                ),
                borderData: FlBorderData(
                  show: true,
                  border: const Border(
                    bottom: BorderSide(color: Color(0xFFE2E8F0)),
                    left: BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                ),
                barGroups: _topVisitedList.asMap().entries.map((entry) {
                  return _makeGroupData(
                    entry.key, 
                    (entry.value['count'] as int).toDouble(),
                    isHighlighted: entry.key == 0, // Highlight the top one
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  BarChartGroupData _makeGroupData(int x, double y, {bool isHighlighted = false}) {
    return BarChartGroupData(
      x: x,
      barRods: [
        BarChartRodData(
          toY: y,
          color: isHighlighted ? const Color(0xFFF59E0B) : const Color(0xFFE2E8F0),
          width: 32,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(12),
            topRight: Radius.circular(12),
          ),
        ),
      ],
    );
  }

  Widget _buildToggle({required bool isMonth, required Function(bool) onToggle}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          _buildToggleItem(
            label: "Month",
            isSelected: isMonth,
            onTap: () => onToggle(true),
          ),
          _buildToggleItem(
            label: "Year",
            isSelected: !isMonth,
            onTap: () => onToggle(false),
          ),
        ],
      ),
    );
  }

  Widget _buildToggleItem({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFF1E40AF) : Colors.transparent,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: isSelected ? Colors.white : const Color(0xFF64748B),
              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
              fontSize: 13,
            ),
          ),
        ),
      ),
    );
  }
}
