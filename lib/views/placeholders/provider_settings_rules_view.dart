import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/routes.dart';
import '../../core/theme.dart';
import '../../state/app_state.dart';
import '../../widgets/slot_filter_chip.dart';

/// Tela 14 — Configuração de Regras e Políticas do Prestador.
///
/// Permite ajustar a janela de cancelamento gratuito, a tolerância máxima de
/// atraso e os dias de funcionamento da agenda, refletindo imediatamente no
/// Checkout e no Histórico do cliente.
class ProviderSettingsRulesView extends StatefulWidget {
  /// Cria a tela [ProviderSettingsRulesView].
  const ProviderSettingsRulesView({super.key});

  @override
  State<ProviderSettingsRulesView> createState() =>
      _ProviderSettingsRulesViewState();
}

class _ProviderSettingsRulesViewState extends State<ProviderSettingsRulesView> {
  static const List<int> _cancellationOptions = [1, 2, 4, 12, 24];
  static const List<int> _toleranceOptions = [5, 10, 15, 20, 30];
  static const List<String> _weekDays = [
    'Seg',
    'Ter',
    'Qua',
    'Qui',
    'Sex',
    'Sáb',
    'Dom',
  ];

  final Set<String> _activeDays = {'Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sáb'};

  void _toggleDay(String day) {
    HapticFeedback.selectionClick();
    setState(() {
      if (_activeDays.contains(day) && _activeDays.length > 1) {
        _activeDays.remove(day);
      } else {
        _activeDays.add(day);
      }
    });
  }

  void _saveAndReturnToAgenda(BuildContext context, AppState appState) {
    HapticFeedback.selectionClick();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            'Regras salvas: cancelamento até ${appState.janelaCancelamentoHoras}h antes e tolerância de ${appState.toleranciaAtrasoMinutos} min.',
          ),
        ),
      );
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      Navigator.of(context).pushReplacementNamed(
        AppRoutes.providerTimeline,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = AppStateScope.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: AppDimensions.screenPadding,
        title: const Text('Regras e Políticas'),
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
                    Text(
                      'Janela de cancelamento gratuito',
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Cancelamento grátis até ${appState.janelaCancelamentoHoras} hora(s) antes do horário agendado.',
                      style: textTheme.bodyMedium,
                    ),
                    const SizedBox(height: AppDimensions.spacingSm),
                    Wrap(
                      spacing: AppDimensions.spacingXs,
                      runSpacing: AppDimensions.spacingXs,
                      children: _cancellationOptions.map((hours) {
                        return AgendaFilterChip(
                          label: '${hours}h antes',
                          selected: appState.janelaCancelamentoHoras == hours,
                          onTap: () => appState.atualizarRegrasPrestador(
                            janelaHoras: hours,
                          ),
                        );
                      }).toList(growable: false),
                    ),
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
                      'Tolerância máxima de atraso',
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Tempo limite de espera: ${appState.toleranciaAtrasoMinutos} minutos.',
                      style: textTheme.bodyMedium,
                    ),
                    const SizedBox(height: AppDimensions.spacingSm),
                    Wrap(
                      spacing: AppDimensions.spacingXs,
                      runSpacing: AppDimensions.spacingXs,
                      children: _toleranceOptions.map((minutes) {
                        return AgendaFilterChip(
                          label: '$minutes min',
                          selected: appState.toleranciaAtrasoMinutos == minutes,
                          onTap: () => appState.atualizarRegrasPrestador(
                            toleranciaMinutos: minutes,
                          ),
                        );
                      }).toList(growable: false),
                    ),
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
                      'Dias de funcionamento da agenda',
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Atendimento ativo em ${_activeDays.length} dia(s) da semana.',
                      style: textTheme.bodyMedium,
                    ),
                    const SizedBox(height: AppDimensions.spacingSm),
                    Wrap(
                      spacing: AppDimensions.spacingXs,
                      runSpacing: AppDimensions.spacingXs,
                      children: _weekDays.map((day) {
                        return AgendaFilterChip(
                          label: day,
                          selected: _activeDays.contains(day),
                          onTap: () => _toggleDay(day),
                        );
                      }).toList(growable: false),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppDimensions.spacingMd),
            FilledButton.icon(
              onPressed: () => _saveAndReturnToAgenda(context, appState),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
              ),
              icon: const Icon(Icons.check_rounded),
              label: const Text('Salvar e voltar à agenda'),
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
          selectedIndex: 2,
          onDestinationSelected: (index) {
            HapticFeedback.selectionClick();
            switch (index) {
              case 0:
                Navigator.of(context).pushNamed(AppRoutes.homeCustomer);
              case 1:
                Navigator.of(context).pushNamed(AppRoutes.catalogServices);
              case 2:
                Navigator.of(context).pushNamed(AppRoutes.providerTimeline);
              case 3:
                Navigator.of(context).pushNamed(AppRoutes.profileSwitch);
            }
          },
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home_rounded),
              label: 'Início',
            ),
            NavigationDestination(
              icon: Icon(Icons.store_mall_directory_outlined),
              selectedIcon: Icon(Icons.store_mall_directory_rounded),
              label: 'Catálogo',
            ),
            NavigationDestination(
              icon: Icon(Icons.calendar_today_outlined),
              selectedIcon: Icon(Icons.calendar_today_rounded),
              label: 'Agenda',
            ),
            NavigationDestination(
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