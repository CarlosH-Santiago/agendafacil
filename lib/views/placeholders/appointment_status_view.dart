import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/routes.dart';
import '../../core/theme.dart';
import '../../models/appointment_model.dart';
import '../../state/app_state.dart';
import '../../widgets/primary_cta_button.dart';
import '../../widgets/service_item_card.dart';

/// Tela 11 — Controle de Status do Atendimento e Confirmação de Cancelamento (11C).
///
/// Permite ao prestador atualizar o status do atendimento em lista acessível
/// e exige confirmação explícita (11C) antes de efetivar um cancelamento.
class AppointmentStatusView extends StatefulWidget {
  /// Cria a tela [AppointmentStatusView].
  const AppointmentStatusView({super.key});

  @override
  State<AppointmentStatusView> createState() => _AppointmentStatusViewState();
}

class _AppointmentStatusViewState extends State<AppointmentStatusView> {
  String? _selectedAppointmentId;

  AppointmentModel? _resolveTarget(AppState appState, Object? routeArgs) {
    final appointments = appState.appointments;
    if (appointments.isEmpty) return null;

    final preferredId =
        _selectedAppointmentId ?? (routeArgs is String ? routeArgs : null);
    if (preferredId != null) {
      for (final apt in appointments) {
        if (apt.id == preferredId) return apt;
      }
    }
    return appState.proximoAgendamento ?? appointments.first;
  }

  void _applyStatusChange(
    AppState appState,
    AppointmentModel target,
    AppointmentStatus status,
  ) {
    appState.alterarStatusAgendamento(target.id, status);
    switch (status) {
      case AppointmentStatus.finalizado:
        appState.setProviderFeedback(
          title: 'Atendimento finalizado',
          subtitle: 'O status já aparece na agenda.',
        );
      case AppointmentStatus.cancelado:
        appState.setProviderFeedback(
          title: 'Atendimento cancelado',
          subtitle: 'O status foi atualizado na agenda.',
          isError: true,
        );
      case AppointmentStatus.emAndamento:
        appState.setProviderFeedback(
          title: 'Status atualizado',
          subtitle:
              'O atendimento de ${target.cliente} está em andamento.',
        );
      case AppointmentStatus.confirmado:
        appState.setProviderFeedback(
          title: 'Status atualizado',
          subtitle: 'O atendimento de ${target.cliente} está confirmado.',
        );
    }
  }

  Future<void> _confirmCancelFlow(
    AppState appState,
    AppointmentModel target,
  ) async {
    HapticFeedback.selectionClick();
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) {
        final textTheme = Theme.of(sheetContext).textTheme;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppDimensions.screenPadding,
              4,
              AppDimensions.screenPadding,
              AppDimensions.spacingMd,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Cancelar atendimento',
                  style: textTheme.titleLarge,
                ),
                const SizedBox(height: AppDimensions.spacingSm),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppDimensions.spacingSm),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          target.servicoNome,
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${target.cliente} • ${target.dataFormatada} • ${target.horarioIntervalo}',
                          style: textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppDimensions.spacingSm),
                Container(
                  padding: const EdgeInsets.all(AppDimensions.spacingSm),
                  decoration: BoxDecoration(
                    color: AppColors.errorContainer,
                    borderRadius:
                        BorderRadius.circular(AppDimensions.cardRadius),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Cancelar atendimento?',
                        style: textTheme.titleMedium?.copyWith(
                          color: AppColors.errorForeground,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'O cliente verá o novo status na lista de reservas e o horário voltará a ficar livre.',
                        style: textTheme.bodyMedium?.copyWith(
                          color: AppColors.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppDimensions.spacingMd),
                PrimaryCtaButton(
                  label: 'Confirmar cancelamento',
                  backgroundColor: AppColors.errorForeground,
                  onPressed: () => Navigator.of(sheetContext).pop(true),
                ),
                const SizedBox(height: AppDimensions.spacingXs),
                PrimaryCtaButton(
                  label: 'Manter atendimento',
                  isOutlined: true,
                  onPressed: () => Navigator.of(sheetContext).pop(false),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (confirmed != true || !mounted) return;
    _applyStatusChange(appState, target, AppointmentStatus.cancelado);
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  void _returnToAgenda() {
    HapticFeedback.selectionClick();
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      Navigator.of(context).pushReplacementNamed(AppRoutes.providerTimeline);
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = AppStateScope.of(context);
    final routeArgs = ModalRoute.of(context)?.settings.arguments;
    final target = _resolveTarget(appState, routeArgs);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Voltar',
          constraints: const BoxConstraints(
            minWidth: AppDimensions.minTouchTarget,
            minHeight: AppDimensions.minTouchTarget,
          ),
          onPressed: _returnToAgenda,
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: const Text('Detalhes do atendimento'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppDimensions.screenPadding),
          children: [
            if (target == null)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(AppDimensions.spacingSm),
                  child:
                      Text('Nenhum atendimento disponível para gerenciamento.'),
                ),
              )
            else ...[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppDimensions.spacingSm),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        target.cliente,
                        style: textTheme.titleLarge,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${target.servicoNome} • ${target.dataFormatada}',
                        style: textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: Text('Horário', style: textTheme.bodyMedium),
                          ),
                          const SizedBox(width: AppDimensions.spacingXs),
                          Flexible(
                            child: Text(
                              target.horarioIntervalo,
                              textAlign: TextAlign.end,
                              style: textTheme.bodyLarge?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      AppointmentStatusBadge(status: target.status),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppDimensions.spacingMd),
              Text(
                'Atualizar status',
                style: textTheme.titleLarge,
              ),
              const SizedBox(height: AppDimensions.spacingXs),
              ...AppointmentStatus.values.map((status) {
                final isCurrent = target.status == status;
                return Padding(
                  padding: const EdgeInsets.only(
                    bottom: AppDimensions.spacingXs,
                  ),
                  child: _StatusRadioTile(
                    status: status,
                    selected: isCurrent,
                    onTap: () {
                      if (status == AppointmentStatus.cancelado) {
                        _confirmCancelFlow(appState, target);
                        return;
                      }
                      HapticFeedback.selectionClick();
                      _applyStatusChange(appState, target, status);
                      if (Navigator.of(context).canPop()) {
                        Navigator.of(context).pop();
                      }
                    },
                  ),
                );
              }),
            ],
          ],
        ),
      ),
      bottomNavigationBar: ThumbZoneBottomBar(
        child: PrimaryCtaButton(
          label: 'Voltar à agenda',
          isOutlined: true,
          onPressed: _returnToAgenda,
        ),
      ),
    );
  }
}

class _StatusRadioTile extends StatelessWidget {
  const _StatusRadioTile({
    required this.status,
    required this.selected,
    required this.onTap,
  });

  final AppointmentStatus status;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? const Color(0xFFEAF2FF) : AppColors.surface,
      borderRadius: BorderRadius.circular(AppDimensions.controlRadius),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppDimensions.controlRadius),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(
            minHeight: AppDimensions.minTouchTarget,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: AppDimensions.spacingSm,
            vertical: 12,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppDimensions.controlRadius),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.outline,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Icon(
                selected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_off_rounded,
                color: selected ? AppColors.primary : AppColors.primaryDark,
                size: 22,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  status.label,
                  style: TextStyle(
                    color: AppColors.onSurface,
                    fontSize: 15,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
