import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme.dart';
import '../../state/app_state.dart';
import '../../widgets/agenda_bottom_nav.dart';
import '../../widgets/primary_cta_button.dart';
import '../../widgets/slot_filter_chip.dart';

/// Tela 14 — Configuração de Regras e Políticas do Prestador (14A).
///
/// Persiste janela de cancelamento, tolerância de atraso, dias de funcionamento
/// e expediente diretamente no [AppState], exibindo feedback `14A · Políticas
/// atualizadas` após o salvamento.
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

  final ScrollController _scrollController = ScrollController();
  bool _savedFeedbackVisible = false;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _toggleDay(AppState appState, String day) {
    HapticFeedback.selectionClick();
    final updated = Set<String>.from(appState.diasFuncionamento);
    if (updated.contains(day) && updated.length > 1) {
      updated.remove(day);
    } else {
      updated.add(day);
    }
    appState.atualizarRegrasPrestador(diasFuncionamento: updated);
    setState(() => _savedFeedbackVisible = false);
  }

  void _savePolicies(BuildContext context, AppState appState) {
    HapticFeedback.selectionClick();
    appState.atualizarRegrasPrestador(
      janelaHoras: appState.janelaCancelamentoHoras,
      toleranciaMinutos: appState.toleranciaAtrasoMinutos,
      diasFuncionamento: appState.diasFuncionamento,
    );
    setState(() => _savedFeedbackVisible = true);
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        0,
        duration: AppDurations.routeTransition,
        curve: Curves.easeOutCubic,
      );
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            'Políticas salvas: cancelamento até ${appState.janelaCancelamentoHoras}h antes e tolerância de ${appState.toleranciaAtrasoMinutos} min.',
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final appState = AppStateScope.of(context);
    final textTheme = Theme.of(context).textTheme;
    final canPop = Navigator.of(context).canPop();

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: canPop,
        titleSpacing: canPop ? 0 : AppDimensions.screenPadding,
        title: const Text('Políticas da agenda'),
      ),
      body: SafeArea(
        child: ListView(
          controller: _scrollController,
          padding: const EdgeInsets.all(AppDimensions.screenPadding),
          children: [
            if (_savedFeedbackVisible) ...[
              Container(
                padding: const EdgeInsets.all(AppDimensions.spacingSm),
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF2FF),
                  borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Políticas atualizadas',
                      style: textTheme.titleMedium?.copyWith(
                        color: AppColors.primaryDark,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'As regras já aparecem no resumo de novas reservas.',
                      style: textTheme.bodyMedium?.copyWith(
                        color: AppColors.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppDimensions.spacingSm),
            ],
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppDimensions.spacingSm),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Cancelamento e remarcação',
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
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
                          onTap: () {
                            appState.atualizarRegrasPrestador(
                              janelaHoras: hours,
                            );
                            setState(() => _savedFeedbackVisible = false);
                          },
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
                      'Tolerância de atraso',
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Tempo máximo de espera: ${appState.toleranciaAtrasoMinutos} minutos.',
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
                          onTap: () {
                            appState.atualizarRegrasPrestador(
                              toleranciaMinutos: minutes,
                            );
                            setState(() => _savedFeedbackVisible = false);
                          },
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
                      'Dias de funcionamento',
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Atendimento ativo em ${appState.diasFuncionamento.length} dia(s) da semana.',
                      style: textTheme.bodyMedium,
                    ),
                    const SizedBox(height: AppDimensions.spacingSm),
                    Wrap(
                      spacing: AppDimensions.spacingXs,
                      runSpacing: AppDimensions.spacingXs,
                      children: _weekDays.map((day) {
                        return AgendaFilterChip(
                          label: day,
                          selected: appState.diasFuncionamento.contains(day),
                          onTap: () => _toggleDay(appState, day),
                        );
                      }).toList(growable: false),
                    ),
                    const SizedBox(height: AppDimensions.spacingSm),
                    Row(
                      children: [
                        Expanded(
                          child: Text('Expediente', style: textTheme.bodyMedium),
                        ),
                        const SizedBox(width: AppDimensions.spacingXs),
                        Flexible(
                          child: Text(
                            appState.horarioExpediente,
                            textAlign: TextAlign.end,
                            style: textTheme.bodyLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            if (!canPop) ...[
              const SizedBox(height: AppDimensions.spacingMd),
              PrimaryCtaButton(
                label: 'Salvar políticas',
                onPressed: () => _savePolicies(context, appState),
              ),
            ],
          ],
        ),
      ),
      bottomNavigationBar: canPop
          ? ThumbZoneBottomBar(
              child: PrimaryCtaButton(
                label: 'Salvar políticas',
                onPressed: () => _savePolicies(context, appState),
              ),
            )
          : const AgendaBottomNav.provider(currentIndex: 1),
    );
  }
}
