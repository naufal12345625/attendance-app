import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'dart:io';
import '../models/attendance_record.dart';
import '../services/firebase_service.dart';
import '../widgets/export_report_widget.dart';

class AttendanceHistoryScreen extends StatefulWidget {
  const AttendanceHistoryScreen({super.key});

  @override
  State<AttendanceHistoryScreen> createState() =>
      _AttendanceHistoryScreenState();
}

class _AttendanceHistoryScreenState extends State<AttendanceHistoryScreen> {
  List<AttendanceRecord> _attendanceRecords = [];
  bool _isLoading = true;
  DateTime _selectedDate = DateTime.now();
  String _selectedFilter = 'All'; // All, Check In, Check Out

  @override
  void initState() {
    super.initState();
    _loadAttendanceRecords();
  }

  Future<void> _loadAttendanceRecords() async {
    setState(() => _isLoading = true);

    try {
      List<AttendanceRecord> records =
          await FirebaseService.getAttendanceRecords(_selectedDate);

      setState(() {
        _attendanceRecords = records;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      _showErrorSnackBar('Gagal memuat data absensi: $e');
    }
  }

  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
          ),
          child: child!,
        );
      },
    );

    if (picked != null && picked != _selectedDate) {
      setState(() => _selectedDate = picked);
      _loadAttendanceRecords();
    }
  }

  List<AttendanceRecord> _getFilteredRecords() {
    if (_selectedFilter == 'All') return _attendanceRecords;
    AttendanceType filterType =
        _selectedFilter == 'Check In' ? AttendanceType.checkIn : AttendanceType.checkOut;
    return _attendanceRecords.where((r) => r.type == filterType).toList();
  }

  void _showExportDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF1E1E28),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(
            children: const [
              Icon(Icons.file_download, color: Color(0xFFFFD700)),
              SizedBox(width: 8),
              Text('Export Data Absensi', style: TextStyle(color: Colors.white)),
            ],
          ),
          content: const SizedBox(width: double.maxFinite, child: ExportReportWidget()),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Tutup', style: TextStyle(color: Colors.white70)),
            ),
          ],
        );
      },
    );
  }

  void _showErrorSnackBar(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: Colors.red),
    );
  }

  void _showRecordDetails(AttendanceRecord record) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E28),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Icon(record.type == AttendanceType.checkIn ? Icons.login : Icons.logout,
                color: record.type == AttendanceType.checkIn ? Colors.green : Colors.red),
            const SizedBox(width: 8),
            Text(record.type == AttendanceType.checkIn ? 'Detail Check In' : 'Detail Check Out',
                style: const TextStyle(color: Colors.white)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildDetailRow('User', record.userName),
            _buildDetailRow('Waktu', DateFormat('HH:mm:ss').format(record.timestamp)),
            _buildDetailRow('Tanggal',
                DateFormat('EEEE, dd MMM yyyy').format(record.timestamp)),
            if (record.confidence != null)
              _buildDetailRow('Confidence',
                  '${(record.confidence! * 100).toStringAsFixed(1)}%'),
            const Divider(color: Colors.white24, height: 20),
            if (record.photoPath != null && File(record.photoPath!).existsSync())
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.file(File(record.photoPath!), height: 180, fit: BoxFit.cover),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Tutup', style: TextStyle(color: Colors.white70)),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: RichText(
        text: TextSpan(
          style: const TextStyle(color: Colors.white70, fontSize: 14),
          children: [
            TextSpan(
                text: "$label: ",
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            TextSpan(text: value),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final records = _getFilteredRecords();

    return Scaffold(
      backgroundColor: const Color(0xFF181A20),
      appBar: AppBar(
        backgroundColor: Colors.black.withOpacity(0.4),
        elevation: 0,
        title: const Text("Riwayat Absensi",
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: const Icon(Icons.file_download, color: Color(0xFFFFD700)),
            onPressed: _showExportDialog,
          )
        ],
      ),
      body: Column(
        children: [
          // Filter Section
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Card(
              color: const Color(0xFF232526),
              elevation: 4,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  children: [
                    Expanded(
                      child: DropdownButton<String>(
                        value: _selectedFilter,
                        dropdownColor: const Color(0xFF232526),
                        underline: const SizedBox(),
                        iconEnabledColor: Colors.white,
                        items: const [
                          DropdownMenuItem(
                              value: 'All',
                              child: Text("Semua", style: TextStyle(color: Colors.white))),
                          DropdownMenuItem(
                              value: 'Check In',
                              child: Text("Check In", style: TextStyle(color: Colors.white))),
                          DropdownMenuItem(
                              value: 'Check Out',
                              child: Text("Check Out", style: TextStyle(color: Colors.white))),
                        ],
                        onChanged: (val) => setState(() => _selectedFilter = val!),
                      ),
                    ),
                    ElevatedButton.icon(
                      onPressed: _selectDate,
                      icon: const Icon(Icons.date_range),
                      label: Text(DateFormat('dd MMM yyyy').format(_selectedDate)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFFFD700),
                        foregroundColor: Colors.black,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    )
                  ],
                ),
              ),
            ),
          ),

          // Records
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: Color(0xFFFFD700)))
                : records.isEmpty
                    ? const Center(
                        child: Text("Tidak ada data",
                            style: TextStyle(color: Colors.white70, fontSize: 16)))
                    : ListView.separated(
                        padding: const EdgeInsets.all(16),
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemCount: records.length,
                        itemBuilder: (_, i) {
                          final record = records[i];
                          return InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: () => _showRecordDetails(record),
                            child: Card(
                              elevation: 6,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16)),
                              child: Container(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: record.type == AttendanceType.checkIn
                                        ? [Colors.green.shade400, Colors.green.shade700]
                                        : [Colors.red.shade400, Colors.red.shade700],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  ),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor: Colors.white,
                                    child: Icon(
                                        record.type == AttendanceType.checkIn
                                            ? Icons.login
                                            : Icons.logout,
                                        color: record.type == AttendanceType.checkIn
                                            ? Colors.green
                                            : Colors.red),
                                  ),
                                  title: Text(record.userName,
                                      style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold)),
                                  subtitle: Text(
                                    DateFormat('dd MMM yyyy • HH:mm:ss')
                                        .format(record.timestamp),
                                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                                  ),
                                  trailing: const Icon(Icons.arrow_forward_ios,
                                      size: 18, color: Colors.white),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
          )
        ],
      ),
    );
  }
}
