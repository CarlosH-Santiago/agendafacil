import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/routes.dart';
import '../core/theme.dart';

/// Barra de navegação inferior padronizada do AgendaFácil (Cliente e Prestador).
///
/// Mantém 3 destinos fixos por modo de uso com identidade visual azul Material 3
/// e substituição limpa de pilha para evitar empilhamento infinito no botão Voltar.
class AgendaBottomNav extends StatelessWidget {
  /// Barra de navegação do fluxo do Cliente (`Início`, `Reservas`, `Perfil`).
  const AgendaBottomNav.customer({
    super.key,
    required this.currentIndex,
  }) : _isProvider = false;

  /// Barra de navegação do fluxo do Prestador (`Agenda`, `Políticas`, `Perfil`).
  const AgendaBottomNav.provider({
    super.key,
    required this.currentIndex,
  }) : _isProvider = true;

  /// Índice da aba atualmente ativa (0 a 2).
  final int currentIndex;
  final bool _isProvider;

  void _navigateTo(BuildContext context, int index) {
    if (index == currentIndex) return;
    HapticFeedback.selectionClick();

    final String targetRoute;
    if (_isProvider) {
      targetRoute = switch (index) {
        0 => AppRoutes.providerTimeline,
        1 => AppRoutes.providerSettingsRules,
        _ => AppRoutes.profileSwitch,
      };
    } else {
      targetRoute = switch (index) {
        0 => AppRoutes.homeCustomer,
        1 => AppRoutes.customerHistory,
        _ => AppRoutes.profileSwitch,
      };
    }

    Navigator.of(context).pushNamedAndRemoveUntil(
      targetRoute,
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    const destinationsCustomer = [
      NavigationDestination(
        icon: Icon(Icons.home_outlined),
        selectedIcon: Icon(Icons.home_rounded),
        label: 'Início',
      ),
      NavigationDestination(
        icon: Icon(Icons.receipt_long_outlined),
        selectedIcon: Icon(Icons.receipt_long_rounded),
        label: 'Reservas',
      ),
      NavigationDestination(
        icon: Icon(Icons.person_outline_rounded),
        selectedIcon: Icon(Icons.person_rounded),
        label: 'Perfil',
      ),
    ];

    const destinationsProvider = [
      NavigationDestination(
        icon: Icon(Icons.calendar_today_outlined),
        selectedIcon: Icon(Icons.calendar_today_rounded),
        label: 'Agenda',
      ),
      NavigationDestination(
        icon: Icon(Icons.tune_outlined),
        selectedIcon: Icon(Icons.tune_rounded),
        label: 'Políticas',
      ),
      NavigationDestination(
        icon: Icon(Icons.person_outline_rounded),
        selectedIcon: Icon(Icons.person_rounded),
        label: 'Perfil',
      ),
    ];

    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(
          top: BorderSide(color: AppColors.outline),
        ),
      ),
      child: NavigationBar(
        selectedIndex: currentIndex.clamp(0, 2),
        onDestinationSelected: (index) => _navigateTo(context, index),
        destinations: _isProvider ? destinationsProvider : destinationsCustomer,
      ),
    );
  }
}
