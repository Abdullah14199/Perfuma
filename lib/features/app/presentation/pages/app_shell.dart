import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/utils/responsive_util.dart';
import '../../../cart/presentation/bloc/cart_bloc.dart';
import '../../../cart/presentation/bloc/cart_state.dart';

class AppShell extends StatefulWidget {
  final StatefulNavigationShell navigationShell;

  const AppShell({super.key, required this.navigationShell});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  static const _destinations = [
    _NavDest(icon: Icons.home_outlined, activeIcon: Icons.home, label: AppStrings.home),
    _NavDest(icon: Icons.shopping_bag_outlined, activeIcon: Icons.shopping_bag, label: AppStrings.cart),
    _NavDest(icon: Icons.receipt_long_outlined, activeIcon: Icons.receipt_long, label: AppStrings.orders),
    _NavDest(icon: Icons.person_outline, activeIcon: Icons.person, label: AppStrings.profile),
  ];

  void _onTap(int index) {
    widget.navigationShell.goBranch(
      index,
      initialLocation: index == widget.navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = ResponsiveUtil.isDesktop(context);

    if (isDesktop) {
      return _DesktopShell(
        navigationShell: widget.navigationShell,
        destinations: _destinations,
        onTap: _onTap,
      );
    }

    return _MobileShell(
      navigationShell: widget.navigationShell,
      destinations: _destinations,
      onTap: _onTap,
    );
  }
}

class _MobileShell extends StatelessWidget {
  final StatefulNavigationShell navigationShell;
  final List<_NavDest> destinations;
  final void Function(int) onTap;

  const _MobileShell({
    required this.navigationShell,
    required this.destinations,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: BlocBuilder<CartBloc, CartState>(
        builder: (context, cartState) {
          const navIds = ['nav_home_tab', 'nav_cart_tab', 'nav_orders_tab', 'nav_profile_tab'];
          return BottomNavigationBar(
            currentIndex: navigationShell.currentIndex,
            onTap: onTap,
            items: destinations.asMap().entries.map((entry) {
              final i = entry.key;
              final dest = entry.value;
              final badgedIcon = i == 1
                  ? Badge(
                      isLabelVisible: cartState.totalItems > 0,
                      label: Text('${cartState.totalItems}'),
                      child: Icon(dest.icon),
                    )
                  : Icon(dest.icon);
              final badgedActiveIcon = i == 1
                  ? Badge(
                      isLabelVisible: cartState.totalItems > 0,
                      label: Text('${cartState.totalItems}'),
                      child: Icon(dest.activeIcon),
                    )
                  : Icon(dest.activeIcon);
              return BottomNavigationBarItem(
                icon: Semantics(identifier: navIds[i], button: true, child: badgedIcon),
                activeIcon: Semantics(identifier: navIds[i], button: true, child: badgedActiveIcon),
                label: dest.label,
              );
            }).toList(),
          );
        },
      ),
    );
  }
}

class _DesktopShell extends StatelessWidget {
  final StatefulNavigationShell navigationShell;
  final List<_NavDest> destinations;
  final void Function(int) onTap;

  const _DesktopShell({
    required this.navigationShell,
    required this.destinations,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Row(
        children: [
          BlocBuilder<CartBloc, CartState>(
            builder: (context, cartState) {
              return NavigationRail(
                selectedIndex: navigationShell.currentIndex,
                onDestinationSelected: onTap,
                extended: MediaQuery.of(context).size.width > 1100,
                destinations: destinations.asMap().entries.map((entry) {
                  final i = entry.key;
                  final dest = entry.value;
                  return NavigationRailDestination(
                    icon: i == 1
                        ? Badge(
                            isLabelVisible: cartState.totalItems > 0,
                            label: Text('${cartState.totalItems}'),
                            child: Icon(dest.icon),
                          )
                        : Icon(dest.icon),
                    selectedIcon: i == 1
                        ? Badge(
                            isLabelVisible: cartState.totalItems > 0,
                            label: Text('${cartState.totalItems}'),
                            child: Icon(dest.activeIcon),
                          )
                        : Icon(dest.activeIcon),
                    label: Text(dest.label),
                  );
                }).toList(),
                leading: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: const BoxDecoration(
                      gradient: AppColors.goldGradient,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.spa, color: AppColors.white, size: 22),
                  ),
                ),
              );
            },
          ),
          const VerticalDivider(thickness: 1, width: 1),
          Expanded(child: navigationShell),
        ],
      ),
    );
  }
}

class _NavDest {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  const _NavDest({required this.icon, required this.activeIcon, required this.label});
}
