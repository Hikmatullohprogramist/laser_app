import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../core/di/injection.dart';
import '../core/theme/app_theme.dart';
import '../features/auth/bloc/auth_bloc.dart';
import '../features/services/bloc/services_bloc.dart';
import '../features/services/data/services_repository.dart';
import '../features/clients/bloc/clients_bloc.dart';
import '../features/clients/data/clients_repository.dart';
import '../features/sales/bloc/sale_bloc.dart';
import '../features/sales/data/sales_repository.dart';
import '../features/debts/bloc/org_debts_bloc.dart';
import '../features/debts/data/org_debts_repository.dart';
import '../features/dashboard/bloc/dashboard_bloc.dart';
import '../features/dashboard/data/dashboard_repository.dart';
import '../features/users/bloc/users_bloc.dart';
import '../features/users/data/users_repository.dart';
import '../features/services/ui/services_screen.dart';
import '../features/clients/ui/clients_screen.dart';
import '../features/sales/ui/sale_screen.dart';
import '../features/debts/ui/org_debts_screen.dart';
import '../features/dashboard/ui/dashboard_screen.dart';
import '../features/users/ui/users_screen.dart';
import '../core/database/app_database.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final authBloc = context.read<AuthBloc>();
    final user = (authBloc.state as AuthAuthenticated).user;
    final isAdmin = user.role == 'admin';
    final navItems = _navItems(isAdmin);

    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) =>
              ServicesBloc(getIt<ServicesRepository>())..add(ServicesLoad()),
        ),
        BlocProvider(
          create: (_) =>
              ClientsBloc(getIt<ClientsRepository>())..add(ClientsLoad()),
        ),
        BlocProvider(create: (_) => SaleBloc(getIt<SalesRepository>())),
        BlocProvider(
          create: (_) =>
              OrgDebtsBloc(getIt<OrgDebtsRepository>())..add(OrgDebtsLoad()),
        ),
        BlocProvider(create: (_) => DashboardBloc(getIt<DashboardRepository>())),
        if (isAdmin)
          BlocProvider(
            create: (_) =>
                UsersBloc(getIt<UsersRepository>())..add(UsersLoad()),
          ),
      ],
      child: Scaffold(
        backgroundColor: AppColors.bg,
        body: Row(
          children: [
            _AppSidebar(
              selectedIndex: _selectedIndex,
              onSelect: (i) => setState(() => _selectedIndex = i),
              items: navItems,
              user: user,
              onLogout: () => _logout(context),
            ),
            Expanded(child: navItems[_selectedIndex].screen),
          ],
        ),
      ),
    );
  }

  List<_NavItem> _navItems(bool isAdmin) => [
        const _NavItem(
          icon: Icons.point_of_sale_outlined,
          label: 'Savdo',
          screen: SaleScreen(),
        ),
        const _NavItem(
          icon: Icons.people_outline,
          label: 'Mijozlar',
          screen: ClientsScreen(),
        ),
        const _NavItem(
          icon: Icons.bar_chart_outlined,
          label: 'Hisobot',
          screen: DashboardScreen(),
        ),
        const _NavItem(
          icon: Icons.grid_view_outlined,
          label: 'Xizmatlar',
          screen: ServicesScreen(),
        ),
        const _NavItem(
          icon: Icons.account_balance_outlined,
          label: 'Qarzlar',
          screen: OrgDebtsScreen(),
        ),
        if (isAdmin)
          const _NavItem(
            icon: Icons.manage_accounts_outlined,
            label: 'Foydalanuvchilar',
            screen: UsersScreen(),
          ),
      ];

  void _logout(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Chiqish'),
        content: const Text('Tizimdan chiqmoqchimisiz?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Bekor')),
          FilledButton(
            onPressed: () {
              Navigator.pop(context);
              context.read<AuthBloc>().add(AuthLogoutRequested());
            },
            child: const Text('Chiqish'),
          ),
        ],
      ),
    );
  }
}

// ─── Custom Sidebar ────────────────────────────────────────

class _AppSidebar extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final List<_NavItem> items;
  final User user;
  final VoidCallback onLogout;

  const _AppSidebar({
    required this.selectedIndex,
    required this.onSelect,
    required this.items,
    required this.user,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 216,
      decoration: const BoxDecoration(
        color: AppColors.sidebar,
        border: Border(right: BorderSide(color: AppColors.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Logo
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: Row(
              children: [
                Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: AppColors.accent,
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: const Icon(Icons.grid_on_rounded,
                      color: Colors.white, size: 16),
                ),
                const SizedBox(width: 9),
                const Text(
                  'Lazer POS',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.text,
                    letterSpacing: -0.2,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          const SizedBox(height: 6),

          // Nav items
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              itemCount: items.length,
              itemBuilder: (context, i) => _SidebarItem(
                item: items[i],
                isSelected: i == selectedIndex,
                onTap: () => onSelect(i),
              ),
            ),
          ),

          // Footer: user info
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
            child: Row(
              children: [
                _UserAvatar(name: user.fullName),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user.fullName,
                        style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: AppColors.text),
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        user.role == 'admin' ? 'Admin' : 'Kassir',
                        style: const TextStyle(
                            fontSize: 11, color: AppColors.textTertiary),
                      ),
                    ],
                  ),
                ),
                Tooltip(
                  message: 'Chiqish',
                  child: InkWell(
                    onTap: onLogout,
                    borderRadius: BorderRadius.circular(4),
                    child: const Padding(
                      padding: EdgeInsets.all(4),
                      child: Icon(Icons.logout_outlined,
                          size: 16, color: AppColors.textTertiary),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SidebarItem extends StatefulWidget {
  final _NavItem item;
  final bool isSelected;
  final VoidCallback onTap;

  const _SidebarItem({
    required this.item,
    required this.isSelected,
    required this.onTap,
  });

  @override
  State<_SidebarItem> createState() => _SidebarItemState();
}

class _SidebarItemState extends State<_SidebarItem> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final bg = widget.isSelected
        ? AppColors.sidebarActive
        : _hovered
            ? AppColors.sidebarHover
            : Colors.transparent;

    final textColor =
        widget.isSelected ? AppColors.text : AppColors.textSecondary;

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 80),
          margin: const EdgeInsets.only(bottom: 2),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(5),
          ),
          child: Row(
            children: [
              Icon(widget.item.icon,
                  size: 16,
                  color: widget.isSelected
                      ? AppColors.text
                      : AppColors.textSecondary),
              const SizedBox(width: 9),
              Text(
                widget.item.label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: widget.isSelected
                      ? FontWeight.w500
                      : FontWeight.w400,
                  color: textColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _UserAvatar extends StatelessWidget {
  final String name;
  const _UserAvatar({required this.name});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        color: AppColors.accentLight,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: AppColors.border),
      ),
      child: Center(
        child: Text(
          name.isNotEmpty ? name[0].toUpperCase() : '?',
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppColors.accent,
          ),
        ),
      ),
    );
  }
}

class _NavItem {
  final IconData icon;
  final String label;
  final Widget screen;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.screen,
  });
}
