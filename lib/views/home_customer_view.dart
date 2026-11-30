import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/routes.dart';
import '../core/theme.dart';
import '../models/appointment_model.dart';
import '../models/service_model.dart';
import '../state/app_state.dart';
import '../widgets/agenda_bottom_nav.dart';
import '../widgets/service_item_card.dart';
import '../widgets/slot_filter_chip.dart';

/// Tela 3 — Home / Dashboard do Cliente.
///
/// Centraliza busca imediata, filtro por categoria com alvos >= 48x48 dp,
/// cartão de próximo agendamento com reagendamento em 1 toque e catálogo rápido.
class HomeCustomerView extends StatefulWidget {
  /// Cria a tela inicial do cliente [HomeCustomerView].
  const HomeCustomerView({super.key});

  @override
  State<HomeCustomerView> createState() => _HomeCustomerViewState();
}

class _HomeCustomerViewState extends State<HomeCustomerView> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _handleOneTapRebook(AppState appState, AppointmentModel? reference) {
    HapticFeedback.selectionClick();
    final reserved = appState.reagendarEmUmToque(reference);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 2),
          content: Text(
            reserved
                ? 'Serviço e próximo horário livre pré-selecionados!'
                : 'Serviço selecionado. Escolha um horário livre.',
          ),
        ),
      );
    Navigator.of(context).pushNamed(
      reserved ? AppRoutes.checkout : AppRoutes.slotSelector,
    );
  }

  void _openNotificationsSheet(AppState appState) {
    HapticFeedback.selectionClick();
    final active = appState.agendamentosAtivos;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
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
                  'Notificações e Lembretes',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: AppDimensions.spacingXs),
                if (active.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppDimensions.spacingSm,
                    ),
                    child: Text(
                      'Nenhum lembrete pendente no momento.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  )
                else
                  ...active.map(
                    (apt) => Padding(
                      padding: const EdgeInsets.only(
                        bottom: AppDimensions.spacingXs,
                      ),
                      child: ListTile(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            AppDimensions.controlRadius,
                          ),
                          side: const BorderSide(color: AppColors.outline),
                        ),
                        leading: const CircleAvatar(
                          backgroundColor: AppColors.primaryContainer,
                          foregroundColor: AppColors.primaryDark,
                          child: Icon(Icons.notifications_active_outlined),
                        ),
                        title: Text(
                          apt.servicoNome,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          '${apt.dataFormatada} às ${apt.hora} • ${apt.prestador}',
                        ),
                        onTap: () {
                          Navigator.of(sheetContext).pop();
                          Navigator.of(context)
                              .pushNamed(AppRoutes.customerHistory);
                        },
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = AppStateScope.of(context);
    final textTheme = Theme.of(context).textTheme;
    final nextAppointment = appState.proximoAgendamento;
    final allAppointments = appState.appointments;
    final lastAppointment = nextAppointment ??
        (allAppointments.isNotEmpty ? allAppointments.first : null);
    final filteredServices = appState.filteredServices;
    final nextSlotHour = appState.proximoHorarioDisponivelLabel ?? '10:30';

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppDimensions.screenPadding,
            AppDimensions.spacingSm,
            AppDimensions.screenPadding,
            AppDimensions.spacingMd,
          ),
          children: [
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppColors.primaryContainer,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.calendar_month_rounded,
                    color: AppColors.primaryDark,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Olá, ${appState.userName}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleLarge,
                      ),
                      Text(
                        appState.isGuest
                            ? 'Modo Visitante • Agende sem cadastro'
                            : 'AgendaFácil',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppDimensions.spacingXs),
                _HeaderCircleButton(
                  tooltip: 'Notificações',
                  icon: Icons.notifications_none_rounded,
                  hasBadge: appState.agendamentosAtivos.isNotEmpty,
                  onPressed: () => _openNotificationsSheet(appState),
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.spacingSm),
            Text(
              'O que vamos agendar?',
              style: textTheme.headlineMedium,
            ),
            const SizedBox(height: AppDimensions.spacingSm),
            TextField(
              controller: _searchController,
              onChanged: appState.atualizarBusca,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Buscar serviço ou profissional',
                fillColor: AppColors.surface,
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  color: AppColors.primaryDark,
                ),
                suffixIcon: appState.searchQuery.isNotEmpty
                    ? IconButton(
                        tooltip: 'Limpar busca',
                        constraints: const BoxConstraints(
                          minWidth: AppDimensions.minTouchTarget,
                          minHeight: AppDimensions.minTouchTarget,
                        ),
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          _searchController.clear();
                          appState.atualizarBusca('');
                        },
                        icon: const Icon(Icons.close_rounded),
                      )
                    : null,
              ),
            ),
            const SizedBox(height: AppDimensions.spacingSm),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  AgendaFilterChip(
                    label: 'Todos',
                    selected: appState.selectedCategory == null,
                    onTap: () => appState.selecionarCategoria(null),
                  ),
                  const SizedBox(width: AppDimensions.spacingXs),
                  for (final category in ServiceCategory.values) ...[
                    AgendaFilterChip(
                      label: category.label,
                      selected: appState.selectedCategory == category,
                      onTap: () => appState.selecionarCategoria(category),
                    ),
                    const SizedBox(width: AppDimensions.spacingXs),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppDimensions.spacingMd),
            Text(
              'Próximo agendamento',
              style: textTheme.titleLarge,
            ),
            const SizedBox(height: AppDimensions.spacingXs),
            _NextAppointmentHighlightCard(
              appointment: nextAppointment,
              canRebookLast: lastAppointment != null,
              onOneTapRebook: () =>
                  _handleOneTapRebook(appState, lastAppointment),
              onViewReservations: () {
                HapticFeedback.selectionClick();
                Navigator.of(context).pushNamed(AppRoutes.customerHistory);
              },
              onBookNew: () {
                HapticFeedback.selectionClick();
                Navigator.of(context).pushNamed(AppRoutes.catalogServices);
              },
            ),
            const SizedBox(height: AppDimensions.spacingMd),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'Disponível em breve (${filteredServices.length})',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleLarge,
                  ),
                ),
                TextButton(
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    Navigator.of(context).pushNamed(AppRoutes.catalogServices);
                  },
                  child: const Text('Ver catálogo'),
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.spacingXs),
            if (filteredServices.isEmpty)
              _EmptyFilterCard(
                onReset: () {
                  HapticFeedback.selectionClick();
                  _searchController.clear();
                  appState.atualizarBusca('');
                  appState.selecionarCategoria(null);
                },
              )
            else
              ...filteredServices.map(
                (service) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: ServiceItemCard(
                    service: service,
                    compact: true,
                    availability: 'Hoje · $nextSlotHour',
                    onTap: () {
                      HapticFeedback.selectionClick();
                      appState.selecionarServico(service);
                      Navigator.of(context)
                          .pushNamed(AppRoutes.professionalDetail);
                    },
                    onBookPressed: () {
                      HapticFeedback.selectionClick();
                      appState.selecionarServico(service);
                      Navigator.of(context).pushNamed(AppRoutes.slotSelector);
                    },
                  ),
                ),
              ),
          ],
        ),
      ),
      bottomNavigationBar: const AgendaBottomNav.customer(currentIndex: 0),
    );
  }
}

class _HeaderCircleButton extends StatelessWidget {
  const _HeaderCircleButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
    this.hasBadge = false,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;
  final bool hasBadge;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: tooltip,
      child: Tooltip(
        message: tooltip,
        child: Material(
          color: AppColors.surface,
          shape: const CircleBorder(
            side: BorderSide(color: AppColors.outline),
          ),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onPressed,
            child: SizedBox(
              width: AppDimensions.minTouchTarget,
              height: AppDimensions.minTouchTarget,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Icon(icon, color: AppColors.onSurface, size: 22),
                  if (hasBadge)
                    Positioned(
                      top: 11,
                      right: 11,
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NextAppointmentHighlightCard extends StatelessWidget {
  const _NextAppointmentHighlightCard({
    required this.appointment,
    required this.canRebookLast,
    required this.onOneTapRebook,
    required this.onViewReservations,
    required this.onBookNew,
  });

  final AppointmentModel? appointment;
  final bool canRebookLast;
  final VoidCallback onOneTapRebook;
  final VoidCallback onViewReservations;
  final VoidCallback onBookNew;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    if (appointment == null) {
      return Card(
        color: AppColors.surface,
        child: Padding(
          padding: const EdgeInsets.all(AppDimensions.spacingSm),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Nenhum agendamento ativo',
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Escolha um serviço abaixo ou repita seu último atendimento em 1 toque.',
                style: textTheme.bodyMedium,
              ),
              const SizedBox(height: AppDimensions.spacingSm),
              Wrap(
                spacing: AppDimensions.spacingXs,
                runSpacing: AppDimensions.spacingXs,
                children: [
                  FilledButton.icon(
                    onPressed: onBookNew,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(
                        AppDimensions.minTouchTarget,
                        AppDimensions.minTouchTarget,
                      ),
                    ),
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Agendar agora'),
                  ),
                  if (canRebookLast)
                    OutlinedButton.icon(
                      onPressed: onOneTapRebook,
                      icon: const Icon(Icons.replay_rounded),
                      label: const Text('Reagendar em 1 toque'),
                    ),
                ],
              ),
            ],
          ),
        ),
      );
    }

    final item = appointment!;
    return Container(
      padding: const EdgeInsets.all(AppDimensions.spacingSm),
      decoration: BoxDecoration(
        color: const Color(0xFFEAF2FF),
        borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
        border: Border.all(color: AppColors.primaryContainer),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppointmentStatusBadge(status: item.status),
          const SizedBox(height: 10),
          Text(
            item.servicoNome,
            style: textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${item.prestador} • ${item.dataFormatada} às ${item.hora}',
            style: textTheme.bodyMedium,
          ),
          const SizedBox(height: AppDimensions.spacingSm),
          Wrap(
            spacing: AppDimensions.spacingXs,
            runSpacing: AppDimensions.spacingXs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              OutlinedButton.icon(
                onPressed: onOneTapRebook,
                style: OutlinedButton.styleFrom(
                  backgroundColor: AppColors.surface,
                  foregroundColor: AppColors.primaryDark,
                  side: const BorderSide(color: AppColors.primary),
                ),
                icon: const Icon(Icons.replay_rounded, size: 18),
                label: const Text('Reagendar em 1 toque'),
              ),
              TextButton(
                onPressed: onViewReservations,
                child: const Text('Ver minhas reservas'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EmptyFilterCard extends StatelessWidget {
  const _EmptyFilterCard({required this.onReset});

  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.spacingMd),
        child: Column(
          children: [
            const Icon(
              Icons.search_off_rounded,
              size: 36,
              color: AppColors.onSurfaceVariant,
            ),
            const SizedBox(height: AppDimensions.spacingXs),
            Text(
              'Nenhum serviço encontrado',
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Tente outro termo ou limpe os filtros aplicados.',
              style: textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppDimensions.spacingSm),
            OutlinedButton(
              onPressed: onReset,
              child: const Text('Limpar filtros'),
            ),
          ],
        ),
      ),
    );
  }
}
