import 'package:flutter/material.dart';

import '../../core/routes.dart';
import '../../core/theme.dart';
import '../../state/app_state.dart';

const _profileHighlight = Color(0xFFEAF2FF);

/// Mostra a conta e permite alternar entre as jornadas do AgendaFácil.
class ProfileSwitchView extends StatelessWidget {
  const ProfileSwitchView({super.key});

  void _openHome(BuildContext context) {
    AppStateScope.read(context).alternarPerfil(UserProfile.cliente);
    final navigator = Navigator.of(context);
    var foundHome = false;
    navigator.popUntil((route) {
      foundHome = route.settings.name == AppRoutes.homeCustomer;
      return foundHome || route.isFirst;
    });
    if (!foundHome) {
      navigator.pushReplacementNamed(AppRoutes.homeCustomer);
    }
  }

  void _openProvider(BuildContext context) {
    AppStateScope.read(context).alternarPerfil(UserProfile.prestador);
    Navigator.of(context).pushNamed(AppRoutes.providerTimeline);
  }

  @override
  Widget build(BuildContext context) {
    final appState = AppStateScope.of(context);
    final textTheme = Theme.of(context).textTheme;
    final isProvider = appState.activeProfile == UserProfile.prestador;
    final initials = appState.userName
        .trim()
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .take(2)
        .map((word) => word.characters.first.toUpperCase())
        .join();
    final accountLabel = appState.isGuest
        ? 'Entre com e-mail para acessar sua conta'
        : (appState.userEmail.isEmpty
            ? 'Conta de demonstração'
            : appState.userEmail);

    void openReservations() {
      Navigator.of(context).pushNamed(AppRoutes.customerHistory);
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Perfil'),
        leading: BackButton(
          color: AppColors.primaryDark,
          onPressed: () => _openHome(context),
        ),
      ),
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.all(AppDimensions.screenPadding),
          children: [
            _ProfileCard(
              leading: Text(
                initials,
                style: textTheme.titleLarge?.copyWith(
                  color: AppColors.primaryDark,
                  fontWeight: FontWeight.bold,
                ),
              ),
              title: appState.userName,
              subtitle: accountLabel,
              titleStyle: textTheme.titleLarge,
              subtitleStyle: textTheme.bodyMedium,
              minRowHeight: 56,
              onTap: () => Navigator.of(context).pushNamed(AppRoutes.login),
            ),
            const SizedBox(height: AppDimensions.spacingSm),
            Text('Modo de uso', style: textTheme.titleLarge),
            const SizedBox(height: AppDimensions.spacingSm),
            DecoratedBox(
              decoration: BoxDecoration(
                color: _profileHighlight,
                borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
              ),
              child: Padding(
                padding: const EdgeInsets.all(AppDimensions.spacingSm),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isProvider ? 'Painel do prestador' : 'Visão do cliente',
                      style: textTheme.bodyMedium?.copyWith(
                        color: AppColors.primaryDark,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: AppDimensions.spacingXs),
                    Text(
                      isProvider
                          ? 'Gerencie sua agenda e suas políticas.'
                          : 'Busque serviços e acompanhe suas reservas.',
                      style: textTheme.bodyMedium?.copyWith(
                        color: AppColors.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppDimensions.spacingSm),
            _ProfileCard(
              leading: Icon(
                isProvider
                    ? Icons.home_outlined
                    : Icons.calendar_month_outlined,
                size: 20,
              ),
              title: isProvider ? 'Visão do cliente' : 'Painel do prestador',
              subtitle: isProvider
                  ? 'Volte à busca de serviços'
                  : 'Gerencie sua agenda e suas políticas',
              showChevron: true,
              onTap: isProvider
                  ? () => _openHome(context)
                  : () => _openProvider(context),
            ),
            const SizedBox(height: AppDimensions.spacingSm),
            _ProfileCard(
              leading: const Icon(Icons.list_alt_outlined, size: 20),
              title: 'Minhas reservas',
              subtitle: 'Veja próximos horários e histórico',
              showChevron: true,
              onTap: openReservations,
            ),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        height: 72,
        selectedIndex: 2,
        backgroundColor: AppColors.surface,
        indicatorColor: _profileHighlight,
        onDestinationSelected: (index) {
          switch (index) {
            case 0:
              _openHome(context);
              break;
            case 1:
              openReservations();
              break;
          }
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            label: 'Início',
          ),
          NavigationDestination(
            icon: Icon(Icons.list_alt_outlined),
            label: 'Reservas',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            label: 'Perfil',
          ),
        ],
      ),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({
    required this.leading,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.titleStyle,
    this.subtitleStyle,
    this.minRowHeight = AppDimensions.minTouchTarget,
    this.showChevron = false,
  });

  final Widget leading;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final TextStyle? titleStyle;
  final TextStyle? subtitleStyle;
  final double minRowHeight;
  final bool showChevron;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppDimensions.spacingSm),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: minRowHeight),
            child: Row(
              children: [
                Container(
                  width: AppDimensions.minTouchTarget,
                  height: AppDimensions.minTouchTarget,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.primaryContainer,
                    borderRadius: BorderRadius.circular(
                      AppDimensions.controlRadius,
                    ),
                  ),
                  child: IconTheme.merge(
                    data: const IconThemeData(color: AppColors.primaryDark),
                    child: leading,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: titleStyle ?? textTheme.titleMedium),
                      const SizedBox(height: 2),
                      Text(subtitle, style: subtitleStyle ?? textTheme.bodySmall),
                    ],
                  ),
                ),
                if (showChevron) ...[
                  const SizedBox(width: AppDimensions.spacingXs),
                  const Icon(Icons.chevron_right, color: AppColors.primaryDark),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
