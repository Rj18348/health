import 'dart:io';
import 'package:flutter/material.dart';
import 'package:health/services/firestore_service.dart';
import 'package:health/services/storage_service.dart';

class MedicalReport {
  final String id;
  final String userId;
  final String title;
  final String description;
  final String reportType;
  final String doctorName;
  final String hospitalName;
  final String fileUrl;
  final String fileName;
  final String fileType;
  final int fileSize;
  final DateTime reportDate;
  final DateTime uploadedAt;
  final String uploadedBy;

  MedicalReport({
    required this.id,
    required this.userId,
    required this.title,
    required this.description,
    required this.reportType,
    required this.doctorName,
    required this.hospitalName,
    required this.fileUrl,
    required this.fileName,
    required this.fileType,
    required this.fileSize,
    required this.reportDate,
    required this.uploadedAt,
    required this.uploadedBy,
  });

  // Create from Firestore data
  factory MedicalReport.fromJson(Map<String, dynamic> json, String id) {
    return MedicalReport(
      id: id,
      userId: json['userId'] ?? '',
      title: json['title'] ?? '',
      description: json['description'] ?? '',
      reportType: json['reportType'] ?? 'General',
      doctorName: json['doctorName'] ?? '',
      hospitalName: json['hospitalName'] ?? '',
      fileUrl: json['fileUrl'] ?? '',
      fileName: json['fileName'] ?? '',
      fileType: json['fileType'] ?? 'FILE',
      fileSize: json['fileSize'] ?? 0,
      reportDate: json['reportDate'] != null
          ? DateTime.parse(json['reportDate'])
          : DateTime.now(),
      uploadedAt: json['uploadedAt'] != null
          ? DateTime.parse(json['uploadedAt'])
          : DateTime.now(),
      uploadedBy: json['uploadedBy'] ?? '',
    );
  }

  // Convert to Firestore data
  Map<String, dynamic> toJson() {
    return {
      'userId': userId,
      'title': title,
      'description': description,
      'reportType': reportType,
      'doctorName': doctorName,
      'hospitalName': hospitalName,
      'fileUrl': fileUrl,
      'fileName': fileName,
      'fileType': fileType,
      'fileSize': fileSize,
      'reportDate': reportDate.toIso8601String(),
      'uploadedAt': uploadedAt.toIso8601String(),
      'uploadedBy': uploadedBy,
    };
  }

  // Get readable file size
  String get readableFileSize {
    return StorageService().getReadableFileSize(fileSize);
  }

  // Get report type color
  Color get typeColor {
    switch (reportType.toLowerCase()) {
      case 'lab report':
      case 'blood test':
        return Colors.blue;
      case 'imaging':
      case 'x-ray':
      case 'mri':
        return Colors.green;
      case 'cardiology':
      case 'ecg':
        return Colors.red;
      case 'prescription':
        return Colors.purple;
      default:
        return Colors.grey;
    }
  }

  // Get report type icon
  IconData get typeIcon {
    switch (reportType.toLowerCase()) {
      case 'lab report':
      case 'blood test':
        return Icons.science;
      case 'imaging':
      case 'x-ray':
      case 'mri':
        return Icons.image;
      case 'cardiology':
      case 'ecg':
        return Icons.favorite;
      case 'prescription':
        return Icons.receipt;
      default:
        return Icons.description;
    }
  }
}

class ReportsProvider with ChangeNotifier {
  final FirestoreService _firestoreService = FirestoreService();
  final StorageService _storageService = StorageService();

  List<MedicalReport> _reports = [];
  bool _isLoading = false;
  String? _errorMessage;
  double _uploadProgress = 0.0;

  List<MedicalReport> get reports => _reports;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  double get uploadProgress => _uploadProgress;

  // Load user's medical reports
  Future<void> loadReports(String userId) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final reportsData = await _firestoreService.getHealthRecords(userId, limit: 100);

      _reports = reportsData
          .where((data) => data['fileUrl'] != null) // Only reports with files
          .map((data) => MedicalReport.fromJson(data, data['id']))
          .toList();

      // Sort by upload date (newest first)
      _reports.sort((a, b) => b.uploadedAt.compareTo(a.uploadedAt));
    } catch (e) {
      _errorMessage = 'Failed to load reports: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Upload new medical report
  Future<bool> uploadReport({
    required String userId,
    required File file,
    required String title,
    required String description,
    required String reportType,
    required String doctorName,
    required String hospitalName,
    required DateTime reportDate,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    _uploadProgress = 0.0;
    notifyListeners();

    try {
      // Validate file
      if (!_storageService.isValidMedicalFile(file.path)) {
        throw Exception('Invalid file type. Only PDF, images, and documents are allowed.');
      }

      // Upload file to Firebase Storage
      final fileName = title.replaceAll(' ', '_').toLowerCase();
      final fileUrl = await _storageService.uploadMedicalReport(
        userId: userId,
        file: file,
        fileName: fileName,
        onProgress: (progress) {
          _uploadProgress = progress;
          notifyListeners();
        },
      );

      // Get file metadata
      final fileSize = await _storageService.getFileSize(fileUrl);
      final fileType = _storageService.getFileType(file.path);

      // Create report document
      final reportData = {
        'userId': userId,
        'title': title,
        'description': description,
        'reportType': reportType,
        'doctorName': doctorName,
        'hospitalName': hospitalName,
        'fileUrl': fileUrl,
        'fileName': fileName,
        'fileType': fileType,
        'fileSize': fileSize,
        'reportDate': reportDate.toIso8601String(),
        'uploadedAt': DateTime.now().toIso8601String(),
        'uploadedBy': userId,
      };

      // Save to Firestore
      await _firestoreService.saveHealthRecord(userId, reportData);

      // Reload reports
      await loadReports(userId);

      _uploadProgress = 1.0;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to upload report: $e';
      _isLoading = false;
      _uploadProgress = 0.0;
      notifyListeners();
      return false;
    }
  }

  // Delete medical report
  Future<bool> deleteReport(String userId, MedicalReport report) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      // Delete file from Firebase Storage
      await _storageService.deleteMedicalReport(report.fileUrl);

      // Delete metadata from Firestore
      // Note: This would need to be implemented in FirestoreService
      // For now, we'll just remove from local list
      _reports.removeWhere((r) => r.id == report.id);

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to delete report: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // Get reports by type
  List<MedicalReport> getReportsByType(String type) {
    return _reports.where((report) =>
        report.reportType.toLowerCase() == type.toLowerCase()).toList();
  }

  // Get recent reports (last 30 days)
  List<MedicalReport> getRecentReports() {
    final thirtyDaysAgo = DateTime.now().subtract(const Duration(days: 30));
    return _reports.where((report) =>
        report.uploadedAt.isAfter(thirtyDaysAgo)).toList();
  }

  // Search reports
  List<MedicalReport> searchReports(String query) {
    final lowercaseQuery = query.toLowerCase();
    return _reports.where((report) =>
        report.title.toLowerCase().contains(lowercaseQuery) ||
        report.doctorName.toLowerCase().contains(lowercaseQuery) ||
        report.hospitalName.toLowerCase().contains(lowercaseQuery) ||
        report.reportType.toLowerCase().contains(lowercaseQuery)).toList();
  }

  // Get reports count by type
  Map<String, int> getReportsCountByType() {
    final counts = <String, int>{};
    for (final report in _reports) {
      counts[report.reportType] = (counts[report.reportType] ?? 0) + 1;
    }
    return counts;
  }

  // Clear error message
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  // Reset upload progress
  void resetUploadProgress() {
    _uploadProgress = 0.0;
    notifyListeners();
  }
}
