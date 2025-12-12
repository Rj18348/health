import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:health/providers/auth_provider.dart';
import 'package:health/providers/reports_provider.dart';
import 'package:health/screens/upload_report_screen.dart';
import 'package:health/widgets/custom_button.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedFilter = 'All';

  @override
  void initState() {
    super.initState();
    _loadReports();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadReports() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final reportsProvider = Provider.of<ReportsProvider>(context, listen: false);

    if (authProvider.user != null) {
      await reportsProvider.loadReports(authProvider.user!.uid);
    }
  }

  List<MedicalReport> _getFilteredReports(ReportsProvider reportsProvider) {
    List<MedicalReport> reports = reportsProvider.reports;

    // Apply search filter
    if (_searchQuery.isNotEmpty) {
      reports = reportsProvider.searchReports(_searchQuery);
    }

    // Apply type filter
    if (_selectedFilter != 'All') {
      reports = reports.where((report) => report.reportType == _selectedFilter).toList();
    }

    return reports;
  }

  @override
  Widget build(BuildContext context) {
    final reportsProvider = Provider.of<ReportsProvider>(context);
    final filteredReports = _getFilteredReports(reportsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Medical Reports'),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadReports,
          ),
        ],
      ),
      body: Column(
        children: [
          // Search and Filter Bar
          _buildSearchAndFilterBar(reportsProvider),

          // Reports List
          Expanded(
            child: reportsProvider.isLoading
                ? const Center(child: CircularProgressIndicator())
                : filteredReports.isEmpty
                    ? _buildEmptyState()
                    : _buildReportsList(filteredReports),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const UploadReportScreen()),
          );
        },
        icon: const Icon(Icons.add),
        label: const Text('Upload Report'),
      ),
    );
  }

  Widget _buildSearchAndFilterBar(ReportsProvider reportsProvider) {
    final reportTypes = ['All', ...reportsProvider.getReportsCountByType().keys];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          // Search Bar
          TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: 'Search reports...',
              prefixIcon: const Icon(Icons.search),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            ),
            onChanged: (value) {
              setState(() {
                _searchQuery = value;
              });
            },
          ),
          const SizedBox(height: 12),

          // Filter Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: reportTypes.map((type) {
                final isSelected = _selectedFilter == type;
                final count = type == 'All'
                    ? reportsProvider.reports.length
                    : reportsProvider.getReportsCountByType()[type] ?? 0;

                return Container(
                  margin: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text('$type (${count})'),
                    selected: isSelected,
                    onSelected: (selected) {
                      setState(() {
                        _selectedFilter = selected ? type : 'All';
                      });
                    },
                    backgroundColor: isSelected ? Theme.of(context).primaryColor.withOpacity(0.1) : null,
                    checkmarkColor: Theme.of(context).primaryColor,
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.description_outlined,
            size: 80,
            color: Colors.grey.shade300,
          ),
          const SizedBox(height: 16),
          Text(
            _searchQuery.isNotEmpty || _selectedFilter != 'All'
                ? 'No reports found'
                : 'No Medical Reports',
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            _searchQuery.isNotEmpty || _selectedFilter != 'All'
                ? 'Try adjusting your search or filter'
                : 'Upload your first medical report to get started',
            style: TextStyle(color: Colors.grey.shade600),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          if (_searchQuery.isEmpty && _selectedFilter == 'All')
            CustomButton(
              text: 'Upload Report',
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const UploadReportScreen()),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildReportsList(List<MedicalReport> reports) {
    return RefreshIndicator(
      onRefresh: _loadReports,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: reports.length,
        itemBuilder: (context, index) {
          final report = reports[index];
          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => _viewReport(report),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: report.typeColor.withOpacity(0.1),
                          child: Icon(
                            report.typeIcon,
                            color: report.typeColor,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                report.title,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${report.reportType} • ${report.doctorName.isNotEmpty ? report.doctorName : 'Unknown Doctor'}',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        PopupMenuButton<String>(
                          onSelected: (value) => _handleReportAction(value, report),
                          itemBuilder: (context) => [
                            const PopupMenuItem(
                              value: 'view',
                              child: Text('View'),
                            ),
                            const PopupMenuItem(
                              value: 'download',
                              child: Text('Download'),
                            ),
                            const PopupMenuItem(
                              value: 'share',
                              child: Text('Share with Doctor'),
                            ),
                            const PopupMenuItem(
                              value: 'delete',
                              child: Text('Delete'),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Icon(
                          Icons.calendar_today,
                          size: 16,
                          color: Colors.grey.shade500,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          DateFormat('MMM dd, yyyy').format(report.reportDate),
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Icon(
                          Icons.upload,
                          size: 16,
                          color: Colors.grey.shade500,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          DateFormat('MMM dd').format(report.uploadedAt),
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: report.typeColor.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            report.fileType,
                            style: TextStyle(
                              fontSize: 10,
                              color: report.typeColor,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (report.description.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        report.description,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _showUploadDialog(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Upload Medical Report',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildUploadOption(
                  Icons.camera_alt,
                  'Camera',
                  () => _uploadFromCamera(),
                ),
                _buildUploadOption(
                  Icons.photo_library,
                  'Gallery',
                  () => _uploadFromGallery(),
                ),
                _buildUploadOption(
                  Icons.file_present,
                  'File',
                  () => _uploadFromFile(),
                ),
              ],
            ),
            const SizedBox(height: 24),
            CustomButton(
              text: 'Cancel',
              backgroundColor: Colors.grey,
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUploadOption(IconData icon, String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          CircleAvatar(
            radius: 32,
            backgroundColor: Theme.of(context).primaryColor.withOpacity(0.1),
            child: Icon(icon, color: Theme.of(context).primaryColor, size: 32),
          ),
          const SizedBox(height: 8),
          Text(label),
        ],
      ),
    );
  }

  void _handleReportAction(String action, MedicalReport report) {
    switch (action) {
      case 'view':
        _viewReport(report);
        break;
      case 'download':
        _downloadReport(report);
        break;
      case 'share':
        _shareReport(report);
        break;
      case 'delete':
        _deleteReport(report);
        break;
    }
  }

  void _viewReport(MedicalReport report) {
    // TODO: Implement report viewer - could open in webview or PDF viewer
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Viewing ${report.title}')),
    );
  }

  void _downloadReport(MedicalReport report) {
    // TODO: Implement download functionality
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Downloading ${report.title}')),
    );
  }

  void _shareReport(MedicalReport report) {
    // TODO: Implement share functionality - could generate shareable link
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Sharing ${report.title} with doctor')),
    );
  }

  void _deleteReport(MedicalReport report) {
    final reportsProvider = Provider.of<ReportsProvider>(context, listen: false);
    final authProvider = Provider.of<AuthProvider>(context, listen: false);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Report'),
        content: Text('Are you sure you want to delete "${report.title}"? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.of(context).pop();

              if (authProvider.user != null) {
                final success = await reportsProvider.deleteReport(
                  authProvider.user!.uid,
                  report,
                );

                if (success && mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Report deleted successfully')),
                  );
                }
              }
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _uploadFromCamera() {
    // Implement camera upload
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Camera upload coming soon!')),
    );
  }

  void _uploadFromGallery() {
    // Implement gallery upload
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Gallery upload coming soon!')),
    );
  }

  void _uploadFromFile() {
    // Implement file upload
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('File upload coming soon!')),
    );
  }

  Color _getReportColor(String type) {
    switch (type) {
      case 'Lab Report':
        return Colors.blue;
      case 'Imaging':
        return Colors.green;
      case 'Cardiology':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  IconData _getReportIcon(String type) {
    switch (type) {
      case 'Lab Report':
        return Icons.science;
      case 'Imaging':
        return Icons.image;
      case 'Cardiology':
        return Icons.favorite;
      default:
        return Icons.description;
    }
  }
}
