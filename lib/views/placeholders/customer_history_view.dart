import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/routes.dart';
import '../../core/theme.dart';
import '../../models/appointment_model.dart';
import '../../state/app_state.dart';
import '../../widgets/agenda_bottom_nav.dart';
import '../../widgets/service_item_card.dart';
import '../../widgets/slot_filter_chip.dart';

enum _HistoryFilter {
  todos('Todos'),
  ativos('Ativos'),
  finalizados('Finalizados'),
  cancelados('Cancelados');

  const _HistoryFilter(this.label);

  final String label;
}

/// Tela 12 — Histórico Unificado de Reservas do Cliente.
///
/// Separa reservas em `Próximas` e `Anteriores`, integra sincronização com a
/// agenda do celular, cancelamento protegido por confirmação (Heurística 5),
/// reagendamento em 1 toque (Heurística 7) e acesso à avaliação.
class CustomerHistoryView extends StatefulWidget {
  /// Cria a tela [CustomerHistoryView].
  const CustomerHistoryView({super.key});

  @override
  State<CustomerHistoryView> createState() => _CustomerHistoryViewState();
}

class _CustomerHistoryViewState extends State<CustomerHistoryView> {
  _HistoryFilter _filter = _HistoryFilter.todos;
  final Set<String> _savedCalendarIds = {};

  List<AppointmentModel> _applyFilter(List<AppointmentModel> list) {
    switch (_filter) {
      case _HistoryFilter.todos:
        return list;
      case _HistoryFilter.ativos:
        return list.where((a) => a.isAtivo).toList(growable: false);
      case _HistoryFilter.finalizados:
        return list
            .where((a) => a.status == AppointmentStatus.finalizado)
            .toList(growable: false);
      case _HistoryFilter.cancelados:
        return list
            .where((a) => a.status == AppointmentStatus.cancelado)
            .toList(growable: false);
    }
  }

  void _oneTapRebook(
    BuildContext context,
    AppState appState,
    AppointmentModel apt,
  ) {
    HapticFeedback.selectionClick();
    final reserved = appState.reagendarEmUmToque(apt);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 2),
          content: Text(
            reserved
                ? 'Serviço "${apt.servicoNome}" e próximo horário livre pré-selecionados!'
                : 'Serviço "${apt.servicoNome}" selecionado. Escolha um horário.',
          ),
        ),
      );
    Navigator.of(context).pushNamed(
      reserved ? AppRoutes.checkout : AppRoutes.slotSelector,
    );
  }

  Future<void> _confirmCancel(
    AppState appState,
    AppointmentModel apt,
  ) async {
    HapticFeedback.selectionClick();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Cancelar reserva?'),
          content: Text(
            'Deseja cancelar "${apt.servicoNome}" em ${apt.dataFormatada} às ${apt.hora}? '
            'O cancelamento é gratuito até ${appState.janelaCancelamentoHoras}h antes.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Manter reserva'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.errorForeground,
                foregroundColor: Colors.white,
                minimumSize: const Size(
                  AppDimensions.minTouchTarget,
                  AppDimensions.minTouchTarget,
                ),
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Confirmar cancelamento'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;
    appState.alterarStatusAgendamento(apt.id, AppointmentStatus.cancelado);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Reserva cancelada e horário liberado.'),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final appState = AppStateScope.of(context);
    final textTheme = Theme.of(context).textTheme;
    final items = _applyFilter(appState.appointments);
    final upcoming = items.where((a) => a.isAtivo).toList(growable: false);
    final past = items.where((a) => !a.isAtivo).toList(growable: false);
    final canPop = Navigator.of(context).canPop();

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: canPop,
        titleSpacing: canPop ? 0 : AppDimensions.screenPadding,
        title: const Text('Minhas reservas'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppDimensions.screenPadding),
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.secondaryContainer,
                borderRadius: BorderRadius.circular(AppDimensions.controlRadius),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.info_outline_rounded,
                    size: 18,
                    color: AppColors.successForeground,
                  ),
                  const SizedBox(width: AppDimensions.spacingXs),
                  Expanded(
                    child: Text(
                      'Cancelamento gratuito garantido até ${appState.janelaCancelamentoHoras}h antes do horário marcado.',
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.onSurface,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppDimensions.spacingSm),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _HistoryFilter.values.map((option) {
                  return Padding(
                    padding: const EdgeInsets.only(right: AppDimensions.spacingXs),
                    child: AgendaFilterChip(
                      label: option.label,
                      selected: _filter == option,
                      onTap: () => setState(() => _filter = option),
                    ),
                  );
                }).toList(growable: false),
              ),
            ),
            const SizedBox(height: AppDimensions.spacingSm),
            if (items.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppDimensions.spacingSm),
                  child: Text(
                    'Nenhuma reserva encontrada para o filtro selecionado.',
                    style: textTheme.bodyMedium,
                  ),
                ),
              )
            else ...[
              if (upcoming.isNotEmpty) ...[
                Text('Próximas', style: textTheme.titleLarge),
                const SizedBox(height: AppDimensions.spacingXs),
                ...upcoming.map(
                  (apt) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _ReservationCard(
                      appointment: apt,
                      savedInCalendar: _savedCalendarIds.contains(apt.id),
                      onSaveCalendar: () {
                        HapticFeedback.selectionClick();
                        setState(() => _savedCalendarIds.add(apt.id));
                        ScaffoldMessenger.of(context)
                          ..hideCurrentSnackBar()
                          ..showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Agendamento salvo na agenda do celular!',
                              ),
                            ),
                          );
                      },
                      onCancel: () => _confirmCancel(appState, apt),
                    ),
                  ),
                ),
              ],
              if (past.isNotEmpty) ...[
                if (upcoming.isNotEmpty)
                  const SizedBox(height: AppDimensions.spacingXs),
                Text('Anteriores', style: textTheme.titleLarge),
                const SizedBox(height: AppDimensions.spacingXs),
                ...past.map(
                  (apt) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _ReservationCard(
                      appointment: apt,
                      onRebook: () => _oneTapRebook(context, appState, apt),
                      onRate: apt.status == AppointmentStatus.finalizado
                          ? () {
                              HapticFeedback.selectionClick();
                              Navigator.of(context).pushNamed(
                                AppRoutes.ratingReview,
                                arguments: apt.id,
                              );
                            }
                          : null,
                    ),
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
      bottomNavigationBar: const AgendaBottomNav.customer(currentIndex: 1),
    );
  }
}

class _ReservationCard extends StatelessWidget {
  const _ReservationCard({
    required this.appointment,
    this.savedInCalendar = false,
    this.onSaveCalendar,
    this.onCancel,
    this.onRebook,
    this.onRate,
  });

  final AppointmentModel appointment;
  final bool savedInCalendar;
  final VoidCallback? onSaveCalendar;
  final VoidCallback? onCancel;
  final VoidCallback? onRebook;
  final VoidCallback? onRate;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.spacingSm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: AppointmentStatusBadge(status: appointment.status),
                  ),
                ),
                Text(
                  appointment.valorFormatado,
                  style: textTheme.bodyLarge?.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              appointment.servicoNome,
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${appointment.prestador} • ${appointment.dataFormatada} às ${appointment.hora}',
              style: textTheme.bodyMedium,
            ),
            if (appointment.avaliacaoEstrelas != null) ...[
              const SizedBox(height: AppDimensions.spacingXs),
              Row(
                children: [
                  const Icon(
                    Icons.star_rounded,
                    size: 16,
                    color: AppColors.warning,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      'Sua avaliação: ${appointment.avaliacaoEstrelas}/5'
                      '${(appointment.comentarioAvaliacao ?? '').isNotEmpty ? ' • "${appointment.comentarioAvaliacao}"' : ''}',
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
            ],
            if (onSaveCalendar != null ||
                onCancel != null ||
                onRebook != null ||
                onRate != null) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: AppDimensions.spacingXs,
                runSpacing: AppDimensions.spacingXs,
                children: [
                  if (onSaveCalendar != null)
                    TextButton.icon(
                      onPressed: onSaveCalendar,
                      icon: Icon(
                        savedInCalendar
                            ? Icons.event_available_rounded
                            : Icons.calendar_today_outlined,
                        size: 18,
                      ),
                      label: Text(
                        savedInCalendar ? 'Salvo na agenda' : 'Salvar na agenda',
                      ),
                    ),
                  if (onCancel != null)
                    TextButton.icon(
                      onPressed: onCancel,
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.errorForeground,
                      ),
                      icon: const Icon(Icons.cancel_outlined, size: 18),
                      label: const Text('Cancelar'),
                    ),
                  if (onRebook != null)
                    TextButton.icon(
                      onPressed: onRebook,
                      icon: const Icon(Icons.replay_rounded, size: 18),
                      label: const Text('Reagendar em 1 toque'),
                    ),
                  if (onRate != null)
                    TextButton.icon(
                      onPressed: onRate,
                      icon: const Icon(Icons.star_outline_rounded, size: 18),
                      label: Text(
                        appointment.avaliacaoEstrelas == null
                            ? 'Avaliar'
                            : 'Editar nota',
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
