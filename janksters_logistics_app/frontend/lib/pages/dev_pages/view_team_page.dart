import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class ViewFullTeamAttendancePage extends StatefulWidget {
  const ViewFullTeamAttendancePage({super.key});

  @override
  State<ViewFullTeamAttendancePage> createState() =>
      _ViewFullTeamAttendancePageState();
}

class _ViewFullTeamAttendancePageState
    extends State<ViewFullTeamAttendancePage> {
  static const _baseUrl = 'https://logistics-app-backend-o9t7.onrender.com';
  static const _primaryRed = Color(0xFFE30F13);
  late Future<Map<String, dynamic>> _attendanceFuture;
  List<_SeasonOption> _seasons = const [
    _SeasonOption(id: 'current', name: 'Current editable season'),
  ];
  String _selectedSeasonId = 'current';

  final ScrollController _horizontalController = ScrollController();
  final ScrollController _verticalController = ScrollController();

  @override
  void initState() {
    super.initState();
    _attendanceFuture = fetchFullTeamAttendance();
    _loadSeasons();
  }

  Future<void> _loadSeasons() async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/attendance/seasons'),
      );
      if (response.statusCode != 200) return;
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final archived = List<dynamic>.from(data['seasons'] ?? [])
          .map(
            (season) => _SeasonOption(
              id: season['id'].toString(),
              name: season['name'].toString(),
            ),
          )
          .toList();
      if (mounted) {
        setState(() {
          _seasons = [
            const _SeasonOption(id: 'current', name: 'Current editable season'),
            ...archived,
          ];
        });
      }
    } catch (_) {
      // Current attendance remains available if history cannot be loaded.
    }
  }

  Future<Map<String, dynamic>> fetchFullTeamAttendance() async {
    final url = Uri.parse('$_baseUrl/attendance/team/full').replace(
      queryParameters: _selectedSeasonId == 'current'
          ? null
          : {'seasonId': _selectedSeasonId},
    );

    final response = await http.get(url);

    if (response.statusCode != 200) {
      throw Exception("Failed to fetch full team attendance");
    }

    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  Color rowBackground(int percent) {
    if (percent >= 75) {
      return Colors.green.withValues(alpha: 0.12);
    } else {
      return Colors.red.withValues(alpha: 0.12);
    }
  }

  String shortDate(String date) {
    final parsed = DateTime.tryParse(date);
    if (parsed != null) return '${parsed.month}/${parsed.day}';
    final parts = date.split('/');
    return parts.length >= 2 ? '${parts[0]}/${parts[1]}' : date;
  }

  Widget _attendanceTable(
    String title,
    List<Map<String, dynamic>> members,
    List<String> dates,
  ) {
    if (members.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 14, 12, 6),
          child: Text(
            '$title (${members.length})',
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: _primaryRed,
            ),
          ),
        ),
        DataTable(
          columnSpacing: 16,
          headingRowHeight: 52,
          dataRowMinHeight: 46,
          dataRowMaxHeight: 46,
          columns: [
            const DataColumn(
              label: SizedBox(
                width: 190,
                child: Text(
                  'Member',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const DataColumn(
              label: Text('%', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
            ...dates.map(
              (date) => DataColumn(
                label: Tooltip(
                  message: date,
                  child: SizedBox(
                    width: 42,
                    child: Center(
                      child: Text(
                        shortDate(date),
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
          rows: members.map((member) {
            final email = member['email'];
            final percent = member['attendancePercent'] as int;
            final row = List<Map<String, dynamic>>.from(member['row']);
            return DataRow(
              color: WidgetStateProperty.all(rowBackground(percent)),
              cells: [
                DataCell(
                  SizedBox(
                    width: 190,
                    child: Text(email, overflow: TextOverflow.ellipsis),
                  ),
                ),
                DataCell(Text('$percent%')),
                ...row.map((cell) {
                  final status = cell['status'];
                  final symbol = status == 'attended'
                      ? '✓'
                      : status == 'missed'
                      ? '✗'
                      : status == 'flagged'
                      ? '⚠'
                      : status == 'not_required'
                      ? 'N/A'
                      : '—';
                  final color = status == 'attended'
                      ? Colors.green
                      : status == 'missed'
                      ? Colors.red
                      : status == 'flagged'
                      ? Colors.orange
                      : status == 'not_required'
                      ? Colors.blueGrey
                      : Colors.grey;
                  final label = status == 'flagged'
                      ? cell['reason'] ?? 'Flagged entry'
                      : status == 'attended'
                      ? '${cell['hours']} hours attended'
                      : status == 'missed'
                      ? 'Absent'
                      : status == 'not_required'
                      ? 'Veteran-only meeting — not required'
                      : 'No record';
                  return DataCell(
                    Tooltip(
                      message: label.toString(),
                      child: Center(
                        child: Text(
                          symbol,
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: color,
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ],
            );
          }).toList(),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _horizontalController.dispose();
    _verticalController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Full Team Attendance"),
        actions: [
          IconButton(
            tooltip: 'Refresh team attendance',
            onPressed: () {
              setState(() {
                _attendanceFuture = fetchFullTeamAttendance();
              });
            },
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _attendanceFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Text("Error loading attendance: ${snapshot.error}"),
            );
          }

          final data = snapshot.data!;
          final dates = List<String>.from(data["dates"]);
          final team = List<Map<String, dynamic>>.from(data["team"]);
          final veterans = team
              .where((member) => member['rookie'] != true)
              .toList();
          final rookies = team
              .where((member) => member['rookie'] == true)
              .toList();

          return Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 20,
                  runSpacing: 12,
                  children: [
                    const Text(
                      "Attendance Overview",
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(
                      width: 260,
                      child: DropdownButtonFormField<String>(
                        value: _selectedSeasonId,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Season',
                          labelStyle: TextStyle(fontFamily: 'Poppins'),
                          border: OutlineInputBorder(),
                          focusedBorder: OutlineInputBorder(
                            borderSide: BorderSide(
                              color: _primaryRed,
                              width: 2,
                            ),
                          ),
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                        ),
                        items: _seasons
                            .map(
                              (season) => DropdownMenuItem(
                                value: season.id,
                                child: Text(
                                  season.name,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontFamily: 'Poppins'),
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (seasonId) {
                          if (seasonId == null) return;
                          setState(() {
                            _selectedSeasonId = seasonId;
                            _attendanceFuture = fetchFullTeamAttendance();
                          });
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                Wrap(
                  spacing: 14,
                  runSpacing: 6,
                  children: const [
                    _AttendanceLegend(
                      icon: '✓',
                      label: 'Attended',
                      color: Colors.green,
                    ),
                    _AttendanceLegend(
                      icon: '✗',
                      label: 'Absent',
                      color: Colors.red,
                    ),
                    _AttendanceLegend(
                      icon: '⚠',
                      label: 'Flagged',
                      color: Colors.orange,
                    ),
                    _AttendanceLegend(
                      icon: '—',
                      label: 'No record',
                      color: Colors.grey,
                    ),
                    _AttendanceLegend(
                      icon: 'N/A',
                      label: 'Not required',
                      color: Colors.blueGrey,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final tableWidth = math.max(
                        constraints.maxWidth,
                        280 + (dates.length * 66.0),
                      );
                      return Scrollbar(
                        controller: _horizontalController,
                        thumbVisibility: true,
                        notificationPredicate: (notification) =>
                            notification.depth == 0,
                        child: SingleChildScrollView(
                          controller: _horizontalController,
                          scrollDirection: Axis.horizontal,
                          child: SizedBox(
                            width: tableWidth,
                            child: Scrollbar(
                              controller: _verticalController,
                              thumbVisibility: true,
                              child: SingleChildScrollView(
                                controller: _verticalController,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _attendanceTable(
                                      'Veterans',
                                      veterans,
                                      dates,
                                    ),
                                    if (veterans.isNotEmpty &&
                                        rookies.isNotEmpty)
                                      const Divider(height: 32, thickness: 2),
                                    _attendanceTable('Rookies', rookies, dates),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _SeasonOption {
  const _SeasonOption({required this.id, required this.name});

  final String id;
  final String name;
}

class _AttendanceLegend extends StatelessWidget {
  const _AttendanceLegend({
    required this.icon,
    required this.label,
    required this.color,
  });

  final String icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          icon,
          style: TextStyle(color: color, fontWeight: FontWeight.bold),
        ),
        const SizedBox(width: 4),
        Text(label),
      ],
    );
  }
}
