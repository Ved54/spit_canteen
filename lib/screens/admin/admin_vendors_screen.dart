import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../providers/app_provider.dart';
import '../../utils/app_theme.dart';
import '../../models/models.dart';
import '../../widgets/custom_button.dart';

class AdminVendorsScreen extends StatefulWidget {
  const AdminVendorsScreen({super.key});

  @override
  State<AdminVendorsScreen> createState() => _AdminVendorsScreenState();
}

class _AdminVendorsScreenState extends State<AdminVendorsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Vendor Management'),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          tabs: const [
            Tab(text: 'Pending'),
            Tab(text: 'Approved'),
            Tab(text: 'All'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildVendorList(VendorStatus.pending),
          _buildVendorList(VendorStatus.approved),
          _buildVendorList(null),
        ],
      ),
    );
  }

  Widget _buildVendorList(VendorStatus? filterStatus) {
    final provider = Provider.of<AppProvider>(context);
    var vendors = provider.vendors;

    if (filterStatus != null) {
      vendors = vendors.where((v) => v.status == filterStatus).toList();
    }

    if (vendors.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.store_outlined,
              size: 80,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 16),
            Text(
              filterStatus == VendorStatus.pending
                  ? 'No pending applications'
                  : filterStatus == VendorStatus.approved
                      ? 'No approved vendors'
                      : 'No vendors',
              style: AppTheme.bodyLarge.copyWith(
                color: AppTheme.textSecondary,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(AppTheme.paddingLarge),
      itemCount: vendors.length,
      itemBuilder: (context, index) {
        return _buildVendorCard(context, vendors[index], provider);
      },
    );
  }

  Widget _buildVendorCard(BuildContext context, Vendor vendor, AppProvider provider) {
    Color statusColor;
    switch (vendor.status) {
      case VendorStatus.pending:
        statusColor = AppTheme.warningColor;
        break;
      case VendorStatus.approved:
        statusColor = AppTheme.successColor;
        break;
      case VendorStatus.rejected:
        statusColor = AppTheme.errorColor;
        break;
      case VendorStatus.suspended:
        statusColor = AppTheme.textSecondary;
        break;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(AppTheme.paddingMedium),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.store,
                    color: statusColor,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        vendor.businessName,
                        style: AppTheme.bodyLarge.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        vendor.ownerName,
                        style: AppTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                _buildStatusChip(vendor.status),
              ],
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(AppTheme.paddingMedium),
            child: Column(
              children: [
                _buildInfoRow(Icons.email, vendor.email),
                const SizedBox(height: 8),
                _buildInfoRow(Icons.phone, vendor.phone),
                const SizedBox(height: 8),
                _buildInfoRow(
                  Icons.calendar_today,
                  'Applied: ${DateFormat('dd MMM yyyy').format(vendor.applicationDate)}',
                ),
              ],
            ),
          ),
          if (vendor.status == VendorStatus.pending) ...[
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(AppTheme.paddingMedium),
              child: Row(
                children: [
                  Expanded(
                    child: CustomButton(
                      text: 'Approve',
                      onPressed: () => _showApproveDialog(context, vendor, provider),
                      backgroundColor: AppTheme.successColor,
                      icon: Icons.check_circle,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: CustomButton(
                      text: 'Reject',
                      onPressed: () => _showRejectDialog(context, vendor, provider),
                      backgroundColor: AppTheme.errorColor,
                      isOutlined: true,
                      icon: Icons.cancel,
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (vendor.status == VendorStatus.approved) ...[
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(AppTheme.paddingMedium),
              child: CustomButton(
                text: 'Suspend Vendor',
                onPressed: () => _showSuspendDialog(context, vendor, provider),
                backgroundColor: AppTheme.warningColor,
                icon: Icons.block,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppTheme.textSecondary),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: AppTheme.bodySmall,
          ),
        ),
      ],
    );
  }

  Widget _buildStatusChip(VendorStatus status) {
    Color color;
    String text;

    switch (status) {
      case VendorStatus.pending:
        color = AppTheme.warningColor;
        text = 'Pending';
        break;
      case VendorStatus.approved:
        color = AppTheme.successColor;
        text = 'Approved';
        break;
      case VendorStatus.rejected:
        color = AppTheme.errorColor;
        text = 'Rejected';
        break;
      case VendorStatus.suspended:
        color = AppTheme.textSecondary;
        text = 'Suspended';
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }

  void _showApproveDialog(BuildContext context, Vendor vendor, AppProvider provider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Approve Vendor'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Approve "${vendor.businessName}"?'),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.successColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Row(
                children: [
                  Icon(Icons.info_outline, color: AppTheme.successColor),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Credentials will be sent to vendor\'s email',
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              provider.updateVendorStatus(vendor.id, VendorStatus.approved);
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('${vendor.businessName} approved successfully'),
                  backgroundColor: AppTheme.successColor,
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.successColor,
              foregroundColor: Colors.white,
            ),
            child: const Text('Approve'),
          ),
        ],
      ),
    );
  }

  void _showRejectDialog(BuildContext context, Vendor vendor, AppProvider provider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reject Vendor'),
        content: Text('Reject "${vendor.businessName}" application?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              provider.updateVendorStatus(vendor.id, VendorStatus.rejected);
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('${vendor.businessName} application rejected'),
                  backgroundColor: AppTheme.errorColor,
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.errorColor,
              foregroundColor: Colors.white,
            ),
            child: const Text('Reject'),
          ),
        ],
      ),
    );
  }

  void _showSuspendDialog(BuildContext context, Vendor vendor, AppProvider provider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Suspend Vendor'),
        content: Text('Suspend "${vendor.businessName}"? They will not be able to access the system.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              provider.updateVendorStatus(vendor.id, VendorStatus.suspended);
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('${vendor.businessName} suspended'),
                  backgroundColor: AppTheme.warningColor,
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.warningColor,
              foregroundColor: Colors.white,
            ),
            child: const Text('Suspend'),
          ),
        ],
      ),
    );
  }
}