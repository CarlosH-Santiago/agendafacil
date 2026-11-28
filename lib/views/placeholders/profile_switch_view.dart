import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/routes.dart';
import '../../core/theme.dart';
import '../../state/app_state.dart';
import '../../widgets/slot_filter_chip.dart';

/// Tela 4 — Perfil e Alternância de Modo (Cliente ↔ Prestador).
///
/// Permite gerenciar dados básicos da conta, converter visita em cadastro
/// completo e comutar instantaneamente entre a Visão do Cliente e o Painel do Prestador.
class ProfileSwitchView extends StatelessWidget {
  /// Cria a tela [ProfileSwitchView].
  const ProfileSwitchView({super.key});

  void _switchProfile(
    BuildContext context,
    AppState appState,
    UserProfile target,
  ) {
    HapticFeedback.selectionClick();
    appState.alternarPerfil(target);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 2),
          content: Text(
            target == UserProfile.prestador
                ? 'Painel do Prestador ativado.'
                : 'Visão do Cliente ativada.',
          ),
        ),
      );
  }

  void _openProviderTimeline(BuildContext context, AppState appState) {
    HapticFeedback.selectionClick();
    if (appState.activeProfile != UserProfile.prestador) {
      appState.alternarPerfil(UserProfile.prestador);
    }
    Navigator.of(context).pushNamed(AppRoutes.providerTimeline);
  }

  @override
  Widget build(BuildContext context) {
    final appState = AppStateScope.of(context);
    final textTheme = Theme.of(context).textTheme;
    final isProvider = appState.activeProfile == UserProfile.prestador;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: AppDimensions.screenPadding,
        title: const Text('Perfil e Alternância de Modo'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppDimensions.screenPadding,
            AppDimensions.spacingXs,
            AppDimensions.screenPadding,
            AppDimensions.spacingMd,
          ),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppDimensions.spacingSm),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 26,
                          backgroundColor: AppColors.primaryContainer,
                          foregroundColor: AppColors.primaryDark,
                          child: Icon(
                            isProvider
                                ? Icons.storefront_rounded
                                : Icons.person_rounded,
                            size: 26,
                          ),
                        ),
                        const SizedBox(width: AppDimensions.spacingSm),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                appState.userName,
                                style: textTheme.titleLarge,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                appState.isGuest
                                    ? 'Acesso rápido como visitante'
                                    : (appState.userEmail.isEmpty
                                        ? 'Conta conectada'
                                        : appState.userEmail),
                                style: textTheme.bodyMedium,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (appState.isGuest) ...[
                      const SizedBox(height: AppDimensions.spacingSm),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.warningContainer,
                          borderRadius: BorderRadius.circular(
                            AppDimensions.controlRadius,
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.info_outline_rounded,
                              color: AppColors.warningForeground,
                              size: 20,
                            ),
                            const SizedBox(width: AppDimensions.spacingXs),
                            Expanded(
                              child: Text(
                                'Você está navegando sem cadastro. Entre com e-mail quando quiser salvar preferências.',
                                style: textTheme.bodySmall?.copyWith(
                                  color: AppColors.warningForeground,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppDimensions.spacingSm),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppDimensions.spacingSm),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Modo de visualização do aplicativo',
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Altere em um toque para testar o fluxo do cliente ou a agenda do profissional.',
                      style: textTheme.bodyMedium,
                    ),
                    const SizedBox(height: AppDimensions.spacingSm),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        isProvider ? 'Painel do Prestador' : 'Visão do Cliente',
                        style: textTheme.titleMedium,
                      ),
                      subtitle: Text(
                        isProvider
                            ? 'Exibindo linha do tempo vertical e regras'
                            : 'Exibindo busca de serviços e agendamentos',
                        style: textTheme.bodySmall,
                      ),
                      value: isProvider,
                      onChanged: (enabled) => _switchProfile(
                        context,
                        appState,
                        enabled ? UserProfile.prestador : UserProfile.cliente,
                      ),
                    ),
                    const SizedBox(height: AppDimensions.spacingXs),
                    Row(
                      children: [
                        Expanded(
                          child: AgendaFilterChip(
                            label: 'Visão do Cliente',
                            icon: Icons.person_outline_rounded,
                            selected: !isProvider,
                            onTap: () => _switchProfile(
                              context,
                              appState,
                              UserProfile.cliente,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppDimensions.spacingXs),
                        Expanded(
                          child: AgendaFilterChip(
                            label: 'Painel do Prestador',
                            icon: Icons.storefront_outlined,
                            selected: isProvider,
                            onTap: () => _switchProfile(
                              context,
                              appState,
                              UserProfile.prestador,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBarTheme(
        data: NavigationBarThemeData(
          indicatorColor: AppColors.secondaryContainer,
          iconTheme: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return const IconThemeData(color: AppColors.success);
            }
            return const IconThemeData(color: AppColors.onSurfaceVariant);
          }),
          labelTextStyle: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return const TextStyle(
                color: AppColors.success,
                fontWeight: FontWeight.w600,
              );
            }
            return const TextStyle(
              color: AppColors.onSurfaceVariant,
              fontWeight: FontWeight.w500,
            );
          }),
        ),
        child: NavigationBar(
          selectedIndex: 3,
          onDestinationSelected: (index) {
            HapticFeedback.selectionClick();
            switch (index) {
              case 0:
                Navigator.of(context).pushNamed(AppRoutes.homeCustomer);
              case 1:
                Navigator.of(context).pushNamed(AppRoutes.catalogServices);
              case 2:
                if (isProvider) {
                  _openProviderTimeline(context, appState);
                } else {
                  Navigator.of(context).pushNamed(AppRoutes.customerHistory);
                }
              case 3:
                break;
            }
          },
          destinations: [
            const NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home_rounded),
              label: 'Início',
            ),
            const NavigationDestination(
              icon: Icon(Icons.store_mall_directory_outlined),
              selectedIcon: Icon(Icons.store_mall_directory_rounded),
              label: 'Catálogo',
            ),
            NavigationDestination(
              icon: Icon(
                isProvider
                    ? Icons.calendar_today_outlined
                    : Icons.history_rounded,
              ),
              selectedIcon: Icon(
                isProvider
                    ? Icons.calendar_today_rounded
                    : Icons.history_rounded,
              ),
              label: isProvider ? 'Agenda' : 'Histórico',
            ),
            const NavigationDestination(
              icon: Icon(Icons.person_outline_rounded),
              selectedIcon: Icon(Icons.person_rounded),
              label: 'Perfil',
            ),
          ],
        ),
      ),
    );
  }
}
