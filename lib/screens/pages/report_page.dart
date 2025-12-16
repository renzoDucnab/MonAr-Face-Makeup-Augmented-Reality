import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:io';
import 'package:excel/excel.dart';
import 'package:path_provider/path_provider.dart';
import 'package:open_file/open_file.dart';
import 'package:permission_handler/permission_handler.dart';

class ReportPage extends StatefulWidget {
  final String token;
  const ReportPage({super.key, required this.token});

  @override
  State<ReportPage> createState() => _ReportPageState();
}

class _ReportPageState extends State<ReportPage> {
  DateTime? _startDate;
  DateTime? _endDate;
  List<Map<String, dynamic>> _salesData = [];
  bool _isLoading = false;
  bool _hasData = true;

  @override
  void initState() {
    super.initState();
    _fetchSalesReportChart(); // Load initial data
  }

  // 🔹 Fetch sales data from API
  Future<void> _fetchSalesReportChart() async {
    setState(() {
      _isLoading = true;
      _hasData = true;
    });

    try {
      final queryParams = {
        if (_startDate != null)
          'start_date': DateFormat('yyyy-MM-dd').format(_startDate!),
        if (_endDate != null)
          'end_date': DateFormat('yyyy-MM-dd').format(_endDate!),
      };

      final uri = Uri.parse(
              'https://rgptechsolution.net/monar_api/public/api/orders/completed/chart')
          .replace(queryParameters: queryParams);

      final response = await http.get(
        uri,
        headers: {
          "Accept": "application/json",
          "Authorization": "Bearer ${widget.token}",
        },
      );

      print(uri.toString());

      if (response.statusCode == 200) {
        final result = jsonDecode(response.body);

        if (result["success"] == true && result["data"] != null) {
          final data = List<Map<String, dynamic>>.from(result["data"]);

          // Ensure all 12 months are included (fill 0 if missing)
          final months = [
            "Jan",
            "Feb",
            "Mar",
            "Apr",
            "May",
            "Jun",
            "Jul",
            "Aug",
            "Sep",
            "Oct",
            "Nov",
            "Dec"
          ];
          final filledData = months.map((m) {
            final found = data.firstWhere(
              (d) => d['month'] == m,
              orElse: () => {'month': m, 'sales': 0.0},
            );
            return {'month': found['month'], 'sales': found['sales']};
          }).toList();

          setState(() {
            _salesData = filledData;
            _hasData = _salesData.isNotEmpty;
          });
        } else {
          setState(() {
            _hasData = false;
            _salesData = [];
          });
        }
      } else {
        setState(() {
          _hasData = false;
          _salesData = [];
        });
      }
    } catch (e) {
      setState(() {
        _hasData = false;
        _salesData = [];
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  // 🔹 Pick start or end date
  Future<void> _pickDate({required bool isStart}) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() {
        if (isStart) {
          _startDate = picked;
        } else {
          _endDate = picked;
        }
      });
    }
  }

  Future<void> _requestStoragePermission() async {
    if (Platform.isAndroid) {
      // ✅ For Android 11 (API 30) and above
      if (await Permission.manageExternalStorage.isGranted) return;

      final status = await Permission.manageExternalStorage.request();
      if (!status.isGranted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Storage permission denied")),
        );
      }
    } else {
      // ✅ For older Android or iOS
      await Permission.storage.request();
    }
  }

  void _generateReport() => _fetchSalesReportChart();

  // 🔹 Export data to Excel
  Future<void> _exportToExcel() async {
    if (_salesData.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("No data available to export")),
      );
      return;
    }

    try {
      await _requestStoragePermission();

      // ✅ Create Excel and remove the default "Sheet1"
      final excel = Excel.createExcel();
      if (excel.sheets.keys.contains('Sheet1')) {
        excel.delete('Sheet1');
      }

      // ✅ Create your own sheet
      final sheet = excel['Sales Report'];
      sheet.appendRow(['Month', 'Sales (₱)']);
      for (var item in _salesData) {
        sheet.appendRow([item['month'], item['sales']]);
      }

      // ✅ Save to public "Downloads" folder
      Directory? downloadsDir;
      if (Platform.isAndroid) {
        downloadsDir = Directory('/storage/emulated/0/Download');
      } else {
        downloadsDir = await getApplicationDocumentsDirectory();
      }

      final filePath = '${downloadsDir.path}/sales_report.xlsx';
      final fileBytes = excel.encode();
      if (fileBytes == null) return;

      final file = File(filePath)
        ..createSync(recursive: true)
        ..writeAsBytesSync(fileBytes);

      await OpenFile.open(file.path);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('✅ Excel file saved to Downloads: $filePath')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('❌ Error exporting Excel: $e')),
      );
    }
  }

  // 🔹 Build date input field
  Widget _buildDateField({
    required String label,
    required DateTime? date,
    required VoidCallback onTap,
  }) {
    final controller = TextEditingController(
      text: date == null ? "" : DateFormat('yyyy-MM-dd').format(date),
    );
    return GestureDetector(
      onTap: onTap,
      child: AbsorbPointer(
        child: TextField(
          controller: controller,
          decoration: InputDecoration(
            labelText: label,
            prefixIcon: const Icon(Icons.calendar_today_outlined),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            hintText: "Select $label",
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(title: const Text("Sales Report")),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 📅 Date Range + Buttons
              Card(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                elevation: 4,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final isSmall = constraints.maxWidth < 600;
                      return isSmall
                          ? Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _buildDateField(
                                  label: "Start Date",
                                  date: _startDate,
                                  onTap: () => _pickDate(isStart: true),
                                ),
                                const SizedBox(height: 12),
                                _buildDateField(
                                  label: "End Date",
                                  date: _endDate,
                                  onTap: () => _pickDate(isStart: false),
                                ),
                                const SizedBox(height: 16),
                                ElevatedButton.icon(
                                  onPressed: _generateReport,
                                  icon: const Icon(Icons.bar_chart_rounded),
                                  label: const Text("Filter Report"),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.blueAccent,
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 18),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                ElevatedButton.icon(
                                  onPressed: _exportToExcel,
                                  icon: const Icon(Icons.download),
                                  label: const Text("Export to Excel"),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.green,
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 18),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                ),
                              ],
                            )
                          : Row(
                              children: [
                                Expanded(
                                  child: _buildDateField(
                                    label: "Start Date",
                                    date: _startDate,
                                    onTap: () => _pickDate(isStart: true),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: _buildDateField(
                                    label: "End Date",
                                    date: _endDate,
                                    onTap: () => _pickDate(isStart: false),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                ElevatedButton.icon(
                                  onPressed: _generateReport,
                                  icon: const Icon(Icons.bar_chart_rounded),
                                  label: const Text("Generate"),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.blueAccent,
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 20, vertical: 18),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                ElevatedButton.icon(
                                  onPressed: _exportToExcel,
                                  icon: const Icon(Icons.download),
                                  label: const Text("Excel"),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.green,
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 20, vertical: 18),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                ),
                              ],
                            );
                    },
                  ),
                ),
              ),
              const SizedBox(height: 30),

              // 🟦 Chart Section
              const Text(
                "📈 Completed Order Sales Chart",
                style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87),
              ),
              const SizedBox(height: 10),
              Card(
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20)),
                elevation: 5,
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: _isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : !_hasData
                          ? const Center(
                              child: Text(
                                "No data found",
                                style:
                                    TextStyle(fontSize: 16, color: Colors.grey),
                              ),
                            )
                          : SizedBox(
                              height: 350,
                              child: LineChart(
                                LineChartData(
                                  backgroundColor: Colors.white,
                                  minY: 0,
                                  gridData: FlGridData(
                                    show: true,
                                    drawVerticalLine: true,
                                    getDrawingHorizontalLine: (value) => FlLine(
                                      color: Colors.grey.withOpacity(0.1),
                                    ),
                                  ),
                                  borderData: FlBorderData(show: false),
                                  titlesData: FlTitlesData(
                                    leftTitles: AxisTitles(
                                      sideTitles: SideTitles(
                                        showTitles: true,
                                        reservedSize: 40,
                                        // getTitlesWidget: (value, _) => Text(
                                        //   "",
                                        //   style: const TextStyle(
                                        //       fontSize: 10, color: Colors.grey),
                                        // ),
                                      ),
                                    ),
                                    bottomTitles: AxisTitles(
                                      sideTitles: SideTitles(
                                        showTitles: true,
                                        getTitlesWidget: (value, _) {
                                          final index = value.toInt();
                                          if (index < 0 ||
                                              index >= _salesData.length) {
                                            return const SizedBox();
                                          }
                                          return Padding(
                                            padding:
                                                const EdgeInsets.only(top: 5.0),
                                            child: Text(
                                              _salesData[index]["month"],
                                              style:
                                                  const TextStyle(fontSize: 10),
                                            ),
                                          );
                                        },
                                      ),
                                    ),
                                    topTitles: AxisTitles(
                                        sideTitles:
                                            SideTitles(showTitles: false)),
                                    rightTitles: AxisTitles(
                                        sideTitles:
                                            SideTitles(showTitles: false)),
                                  ),
                                  lineBarsData: [
                                    LineChartBarData(
                                      isCurved: true,
                                      color: Colors.blueAccent,
                                      barWidth: 4,
                                      dotData: FlDotData(show: true),
                                      belowBarData: BarAreaData(
                                        show: true,
                                        color:
                                            Colors.blueAccent.withOpacity(0.2),
                                      ),
                                      spots: List.generate(
                                        _salesData.length,
                                        (index) => FlSpot(
                                          index.toDouble(),
                                          _salesData[index]["sales"].toDouble(),
                                        ),
                                      ),
                                    ),
                                  ],
                                  lineTouchData: LineTouchData(
                                    enabled: true,
                                    touchTooltipData: LineTouchTooltipData(
                                      tooltipBgColor:
                                          Colors.blueAccent.withOpacity(0.8),
                                      getTooltipItems: (spots) => spots
                                          .map(
                                            (spot) => LineTooltipItem(
                                              "${_salesData[spot.x.toInt()]['month']}\n₱${_salesData[spot.x.toInt()]['sales']}",
                                              const TextStyle(
                                                color: Colors.white,
                                                fontSize: 12,
                                              ),
                                            ),
                                          )
                                          .toList(),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
