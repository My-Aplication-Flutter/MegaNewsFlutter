import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../Models/scraping_test_report.dart';

class ReportHistoryService {
  static const String storageKey = 'provider_health_monitor_reports_v1';
  static const int maxReports = 30;

  Future<List<ScrapingTestReport>> loadReports() async {
    final prefs = await SharedPreferences.getInstance();
    final values = prefs.getStringList(storageKey) ?? [];
    final reports = <ScrapingTestReport>[];
    for (final value in values) {
      try {
        reports.add(ScrapingTestReport.fromJson(
            Map<String, dynamic>.from(jsonDecode(value))));
      } catch (_) {}
    }
    return reports;
  }

  Future<void> saveReport(ScrapingTestReport report) async {
    final prefs = await SharedPreferences.getInstance();
    final values = prefs.getStringList(storageKey) ?? [];
    values.insert(0, jsonEncode(report.toJson()));
    if (values.length > maxReports)
      values.removeRange(maxReports, values.length);
    await prefs.setStringList(storageKey, values);
  }

  Future<void> clear() async =>
      (await SharedPreferences.getInstance()).remove(storageKey);
}
