import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

/// Barra inferior fija de cuatro secciones (RF18).
class MainShell extends StatelessWidget {
  const MainShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: (index) => navigationShell.goBranch(
          index,
          initialLocation: index == navigationShell.currentIndex,
        ),
        destinations: const [
          NavigationDestination(
            icon: _TabIcon(asset: 'assets/images/hoy_tab.png'),
            selectedIcon: _TabIcon(asset: 'assets/images/hoy_tab.png'),
            label: 'Hoy',
          ),
          NavigationDestination(
            icon: _TabIcon(asset: 'assets/images/citas_tab.png'),
            selectedIcon: _TabIcon(asset: 'assets/images/citas_tab.png'),
            label: 'Citas',
          ),
          NavigationDestination(
            icon: _TabIcon(asset: 'assets/images/medicinas_tab.png'),
            selectedIcon: _TabIcon(asset: 'assets/images/medicinas_tab.png'),
            label: 'Medicinas',
          ),
          NavigationDestination(
            icon: _TabIcon(asset: 'assets/images/ajustes_tab.png'),
            selectedIcon: _TabIcon(asset: 'assets/images/ajustes_tab.png'),
            label: 'Ajustes',
          ),
        ],
      ),
    );
  }
}

/// Ilustración propia para una pestaña de la barra inferior.
class _TabIcon extends StatelessWidget {
  const _TabIcon({required this.asset});

  final String asset;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      asset,
      width: 32,
      height: 32,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
      excludeFromSemantics: true,
    );
  }
}
