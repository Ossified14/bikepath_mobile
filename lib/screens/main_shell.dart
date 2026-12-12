import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../providers/auth_provider.dart';
import '../services/api_client.dart';
import '../widgets/app_badge.dart';
import '../widgets/app_button.dart';
import 'dashboard/dashboard_screen.dart';
import 'reports/report_list_screen.dart';
import 'routes/route_list_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _selectedIndex = 0;
  int _pendingReportCount = 0;
  bool _loggingOut = false;
  bool _fetchedPendingBadge = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final isAdmin = AuthScope.of(context).user?.isAdmin ?? false;
    if (isAdmin && !_fetchedPendingBadge) {
      _fetchedPendingBadge = true;
      _refreshPendingCount();
    }
  }

  Future<void> _refreshPendingCount() async {
    try {
      final res = await ApiClient.get('/reports');
      final rawList = res is List
          ? res
          : (res is Map<String, dynamic> ? (res['data'] ?? []) : []);
      final count = (rawList as List)
          .whereType<Map<String, dynamic>>()
          .where((item) => item['status'] == 'pending')
          .length;
      if (mounted) {
        setState(() {
          _pendingReportCount = count;
        });
      }
    } catch (_) {
      // Abaikan jika badge gagal dimuat
    }
  }

  Future<void> _handleLogout() async {
    setState(() {
      _loggingOut = true;
    });
    try {
      await AuthScope.of(context).logout();
    } finally {
      if (mounted) {
        setState(() {
          _loggingOut = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = AuthScope.of(context).user;
    final isAdmin = user?.isAdmin ?? false;

    final List<({String title, NavigationDestination dest, Widget page})> tabs =
        isAdmin
            ? [
                (
                  title: 'Dashboard',
                  dest: const NavigationDestination(
                    icon: Icon(Icons.home_outlined),
                    selectedIcon: Icon(Icons.home),
                    label: 'Dashboard',
                  ),
                  page: DashboardScreen(
                    onOpenRoutes: () {},
                    onOpenReports: () => setState(() => _selectedIndex = 1),
                    onOpenPendingReports: () =>
                        setState(() => _selectedIndex = 2),
                  ),
                ),
                (
                  title: 'Laporan Jalur',
                  dest: NavigationDestination(
                    icon: _buildReportIcon(
                      Icons.warning_amber_outlined,
                      _pendingReportCount,
                    ),
                    selectedIcon: _buildReportIcon(
                      Icons.warning_amber_rounded,
                      _pendingReportCount,
                    ),
                    label: 'Laporan',
                  ),
                  page: ReportListScreen(
                    key: const ValueKey('admin-all-reports'),
                    initialStatusFilter: 'all',
                    onPendingCountChanged: (count) {
                      if (_pendingReportCount != count) {
                        setState(() => _pendingReportCount = count);
                      }
                    },
                  ),
                ),
                (
                  title: 'Verifikasi Laporan',
                  dest: const NavigationDestination(
                    icon: Icon(Icons.verified_outlined),
                    selectedIcon: Icon(Icons.verified),
                    label: 'Verifikasi',
                  ),
                  page: ReportListScreen(
                    key: const ValueKey('admin-pending-reports'),
                    initialStatusFilter: 'pending',
                    onPendingCountChanged: (count) {
                      if (_pendingReportCount != count) {
                        setState(() => _pendingReportCount = count);
                      }
                    },
                  ),
                ),
              ]
            : [
                (
                  title: 'Dashboard',
                  dest: const NavigationDestination(
                    icon: Icon(Icons.home_outlined),
                    selectedIcon: Icon(Icons.home),
                    label: 'Dashboard',
                  ),
                  page: DashboardScreen(
                    onOpenRoutes: () => setState(() => _selectedIndex = 1),
                    onOpenReports: () => setState(() => _selectedIndex = 2),
                    onOpenPendingReports: () =>
                        setState(() => _selectedIndex = 2),
                  ),
                ),
                (
                  title: 'Rute Sepeda',
                  dest: const NavigationDestination(
                    icon: Icon(Icons.alt_route_outlined),
                    selectedIcon: Icon(Icons.alt_route),
                    label: 'Rute',
                  ),
                  page: const RouteListScreen(),
                ),
                (
                  title: 'Laporan Jalur',
                  dest: const NavigationDestination(
                    icon: Icon(Icons.warning_amber_outlined),
                    selectedIcon: Icon(Icons.warning_amber_rounded),
                    label: 'Laporan',
                  ),
                  page: const ReportListScreen(),
                ),
              ];

    final safeIndex = _selectedIndex.clamp(0, tabs.length - 1);
    final currentTab = tabs[safeIndex];

    return Scaffold(
      backgroundColor: AppColors.neutral50,
      appBar: AppBar(
        title: Text(currentTab.title),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (user != null) ...[
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 110),
                    child: Text(
                      user.name,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: AppColors.neutral900,
                      ),
                    ),
                  ),
                  if (isAdmin) ...[
                    const SizedBox(width: 6),
                    const AppBadge(
                      label: 'Admin',
                      variant: AppBadgeVariant.primary,
                    ),
                  ],
                  const SizedBox(width: 10),
                ],
                AppButton(
                  label: _loggingOut ? 'Keluar...' : 'Logout',
                  variant: AppButtonVariant.secondary,
                  onPressed: _loggingOut ? null : _handleLogout,
                  compact: true,
                ),
              ],
            ),
          ),
        ],
      ),
      body: currentTab.page,
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(
            top: BorderSide(color: AppColors.neutral200, width: 1),
          ),
        ),
        child: NavigationBar(
          selectedIndex: safeIndex,
          onDestinationSelected: (idx) {
            setState(() {
              _selectedIndex = idx;
            });
          },
          destinations: tabs.map((t) => t.dest).toList(),
        ),
      ),
    );
  }

  Widget _buildReportIcon(IconData icon, int pendingCount) {
    if (pendingCount <= 0) return Icon(icon);
    return Badge(
      label: Text('$pendingCount'),
      backgroundColor: AppColors.statusPending,
      textColor: AppColors.white,
      child: Icon(icon),
    );
  }
}
