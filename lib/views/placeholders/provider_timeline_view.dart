import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/routes.dart';
import '../../core/theme.dart';
import '../../models/appointment_model.dart';
import '../../state/app_state.dart';
import '../../widgets/agenda_bottom_nav.dart';
import '../../widgets/service_item_card.dart';

enum _TimelineViewMode { dia, semana }

/// Tela 10 — Painel da Agenda do Prestador em Linha do Tempo Vertical (10A).
///
/// Implementada com `CustomScrollView` e `Slivers` no modo retrato para eliminar
/// esmagamento horizontal, oferecendo alternância `Dia | Semana` e avisos
/// contextuais de atualização de status (`11A`, `11B`, `11D`).
class ProviderTimelineView extends StatefulWidget {
  /// Cria a tela [ProviderTimelineView].
  const ProviderTimelineView({super.key});

  @override
  State<ProviderTimelineView> createState() => _ProviderTimelineViewState();
}

class _ProviderTimelineViewState extends State<ProviderTimelineView> {
  _TimelineViewMode _mode = _TimelineViewMode.dia;
  late DateTime _focusedDate;

  static const List<String> _shortWeekdays = [
    'Seg',
    'Ter',
    'Qua',
    'Qui',
    'Sex',
    'Sáb',
    'Dom',
  ];

  static const List<String> _fullWeekdays = [
    'Segunda-feira',
    'Terça-feira',
    'Quarta-feira',
    'Quinta-feira',
    'Sexta-feira',
    'Sábado',
    'Domingo',
  ];

  static const List<String> _months = [
    'janeiro',
    'fevereiro',
    'março',
    'abril',
    'maio',
    'junho',
    'julho',
    'agosto',
    'setembro',
    'outubro',
    'novembro',
    'dezembro',
  ];

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _focusedDate = DateTime(now.year, now.month, now.day);
  }

  DateTime _normalize(DateTime d) => DateTime(d.year, d.month, d.day);

  bool _isAfternoonOrLater(String hora) {
    final hour = int.tryParse(hora.split(':').first) ?? 0;
    return hour >= 12;
  }

  String _formatHeaderDate(DateTime d) {
    final weekday = _fullWeekdays[d.weekday - 1];
    final month = _months[d.month - 1];
    return '$weekday, ${d.day} de $month';
  }

  @override
  Widget build(BuildContext context) {
    final appState = AppStateScope.of(context);
    final textTheme = Theme.of(context).textTheme;
    final appointments = appState.appointments;

    final dayAppointments = appointments
        .where((apt) => _normalize(apt.data) == _focusedDate)
        .toList(growable: false)
      ..sort((a, b) => a.hora.compareTo(b.hora));

    final hasAfternoonAppointments = dayAppointments.any(
      (apt) => _isAfternoonOrLater(apt.hora) && apt.isAtivo,
    );

    final activeCount = appointments.where((apt) => apt.isAtivo).length;
    final completedCount = appointments
        .where((apt) => apt.status == AppointmentStatus.finalizado)
        .length;
    final totalRevenue = appointments
        .where((apt) => apt.status != AppointmentStatus.cancelado)
        .fold<double>(0, (sum, item) => sum + item.valor);

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final weekDays = List<DateTime>.generate(
      6,
      (index) => today.add(Duration(days: index)),
    );

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        titleSpacing: AppDimensions.screenPadding,
        title: const Text('Agenda do prestador'),
      ),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            if (appState.providerFeedbackTitle != null)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppDimensions.screenPadding,
                  AppDimensions.spacingXs,
                  AppDimensions.screenPadding,
                  0,
                ),
                sliver: SliverToBoxAdapter(
                  child: _ProviderFeedbackBanner(
                    title: appState.providerFeedbackTitle!,
                    subtitle: appState.providerFeedbackSubtitle ?? '',
                    isError: appState.providerFeedbackIsError,
                    onDismiss: appState.clearProviderFeedback,
                  ),
                ),
              ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                AppDimensions.screenPadding,
                AppDimensions.spacingXs,
                AppDimensions.screenPadding,
                0,
              ),
              sliver: SliverToBoxAdapter(
                child: Row(
                  children: [
                    Expanded(
                      child: _ViewTogglePill(
                        label: 'Dia',
                        selected: _mode == _TimelineViewMode.dia,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() => _mode = _TimelineViewMode.dia);
                        },
                      ),
                    ),
                    const SizedBox(width: AppDimensions.spacingXs),
                    Expanded(
                      child: _ViewTogglePill(
                        label: 'Semana',
                        selected: _mode == _TimelineViewMode.semana,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() => _mode = _TimelineViewMode.semana);
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SliverPadding(
              padding: EdgeInsets.only(top: AppDimensions.spacingSm),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppDimensions.screenPadding,
              ),
              sliver: SliverToBoxAdapter(
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppDimensions.spacingSm),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Resumo operacional',
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: AppDimensions.spacingXs),
                        Wrap(
                          spacing: AppDimensions.spacingXs,
                          runSpacing: AppDimensions.spacingXs,
                          children: [
                            _KpiChip(
                              label: 'Ativos',
                              value: '$activeCount',
                              color: AppColors.primary,
                            ),
                            _KpiChip(
                              label: 'Concluídos',
                              value: '$completedCount',
                              color: AppColors.successForeground,
                            ),
                            _KpiChip(
                              label: 'Previsto',
                              value:
                                  'R\$ ${totalRevenue.toStringAsFixed(2).replaceAll('.', ',')}',
                              color: AppColors.onSurface,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SliverPadding(
              padding: EdgeInsets.only(top: AppDimensions.spacingSm),
            ),
            if (_mode == _TimelineViewMode.semana) ...[
              SliverPadding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppDimensions.screenPadding,
                ),
                sliver: SliverToBoxAdapter(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: weekDays.map((day) {
                        final selected = day == _focusedDate;
                        return Padding(
                          padding: const EdgeInsets.only(
                            right: AppDimensions.spacingXs,
                          ),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(
                              AppDimensions.controlRadius,
                            ),
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() => _focusedDate = day);
                            },
                            child: Container(
                              constraints: const BoxConstraints(
                                minWidth: 54,
                                minHeight: AppDimensions.minTouchTarget,
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: selected
                                    ? AppColors.primaryContainer
                                    : AppColors.surface,
                                borderRadius: BorderRadius.circular(
                                  AppDimensions.controlRadius,
                                ),
                                border: Border.all(
                                  color: selected
                                      ? AppColors.primary
                                      : AppColors.outline,
                                ),
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    _shortWeekdays[day.weekday - 1],
                                    style: textTheme.bodySmall?.copyWith(
                                      color: selected
                                          ? AppColors.primaryDark
                                          : AppColors.onSurfaceVariant,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    '${day.day}',
                                    style: textTheme.titleMedium?.copyWith(
                                      color: selected
                                          ? AppColors.primaryDark
                                          : AppColors.onSurface,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }).toList(growable: false),
                    ),
                  ),
                ),
              ),
              const SliverPadding(
                padding: EdgeInsets.only(top: AppDimensions.spacingSm),
              ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppDimensions.screenPadding,
                ),
                sliver: SliverList.separated(
                  itemCount: appointments.length,
                  separatorBuilder: (_, __) =>
                      const SizedBox(height: AppDimensions.spacingXs),
                  itemBuilder: (context, index) {
                    final apt = appointments[index];
                    return _TimelineEntryCard(
                      appointment: apt,
                      isLast: index == appointments.length - 1,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        Navigator.of(context).pushNamed(
                          AppRoutes.appointmentStatus,
                          arguments: apt.id,
                        );
                      },
                    );
                  },
                ),
              ),
            ] else ...[
              SliverPadding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppDimensions.screenPadding,
                ),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _formatHeaderDate(_focusedDate),
                        style: textTheme.titleLarge,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${dayAppointments.length} atendimento(s) previsto(s)',
                        style: textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ),
              const SliverPadding(
                padding: EdgeInsets.only(top: AppDimensions.spacingXs),
              ),
              if (dayAppointments.isEmpty)
                const SliverPadding(
                  padding: EdgeInsets.symmetric(
                    horizontal: AppDimensions.screenPadding,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: _FreePeriodCard(
                      title: 'Agenda livre neste dia',
                      subtitle:
                          'Nenhum atendimento marcado para a data selecionada.',
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppDimensions.screenPadding,
                  ),
                  sliver: SliverList.separated(
                    itemCount: dayAppointments.length,
                    separatorBuilder: (_, __) =>
                        const SizedBox(height: AppDimensions.spacingXs),
                    itemBuilder: (context, index) {
                      final apt = dayAppointments[index];
                      return _TimelineEntryCard(
                        appointment: apt,
                        isLast: index == dayAppointments.length - 1,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          Navigator.of(context).pushNamed(
                            AppRoutes.appointmentStatus,
                            arguments: apt.id,
                          );
                        },
                      );
                    },
                  ),
                ),
              if (!hasAfternoonAppointments && dayAppointments.isNotEmpty) ...[
                const SliverPadding(
                  padding: EdgeInsets.only(top: AppDimensions.spacingSm),
                ),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppDimensions.screenPadding,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Tarde', style: textTheme.titleMedium),
                        const SizedBox(height: AppDimensions.spacingXs),
                        const _FreePeriodCard(
                          title: 'Agenda livre à tarde',
                          subtitle:
                              'Nenhum atendimento marcado para este período.',
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
            const SliverPadding(
              padding: EdgeInsets.only(bottom: AppDimensions.spacingMd),
            ),
          ],
        ),
      ),
      bottomNavigationBar: const AgendaBottomNav.provider(currentIndex: 0),
    );
  }
}

class _ProviderFeedbackBanner extends StatelessWidget {
  const _ProviderFeedbackBanner({
    required this.title,
    required this.subtitle,
    required this.isError,
    required this.onDismiss,
  });

  final String title;
  final String subtitle;
  final bool isError;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final bgColor =
        isError ? AppColors.errorContainer : const Color(0xFFEAF2FF);
    final fgColor =
        isError ? AppColors.errorForeground : AppColors.primaryDark;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: textTheme.titleMedium?.copyWith(
                    color: fgColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (subtitle.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: textTheme.bodyMedium?.copyWith(
                      color: AppColors.onSurface,
                    ),
                  ),
                ],
              ],
            ),
          ),
          IconButton(
            tooltip: 'Dispensar aviso',
            constraints: const BoxConstraints(
              minWidth: AppDimensions.minTouchTarget,
              minHeight: AppDimensions.minTouchTarget,
            ),
            onPressed: onDismiss,
            icon: Icon(Icons.close_rounded, color: fgColor, size: 18),
          ),
        ],
      ),
    );
  }
}

class _ViewTogglePill extends StatelessWidget {
  const _ViewTogglePill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primaryContainer : AppColors.surface,
      borderRadius: BorderRadius.circular(AppDimensions.controlRadius),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppDimensions.controlRadius),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(
            minHeight: AppDimensions.minTouchTarget,
          ),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppDimensions.controlRadius),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.outline,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? AppColors.primaryDark : AppColors.onSurface,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

class _FreePeriodCard extends StatelessWidget {
  const _FreePeriodCard({
    required this.title,
    required this.subtitle,
  });

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppDimensions.spacingSm),
      decoration: BoxDecoration(
        color: const Color(0xFFEAF2FF),
        borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: textTheme.titleMedium?.copyWith(
              color: AppColors.primaryDark,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: textTheme.bodyMedium?.copyWith(color: AppColors.onSurface),
          ),
        ],
      ),
    );
  }
}

class _KpiChip extends StatelessWidget {
  const _KpiChip({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(AppDimensions.controlRadius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodySmall),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _TimelineEntryCard extends StatelessWidget {
  const _TimelineEntryCard({
    required this.appointment,
    required this.isLast,
    required this.onTap,
  });

  final AppointmentModel appointment;
  final bool isLast;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 52,
            child: Column(
              children: [
                Text(
                  appointment.hora,
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryDark,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: appointment.status.foregroundColor,
                    shape: BoxShape.circle,
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      color: AppColors.outline,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: AppDimensions.spacingXs),
          Expanded(
            child: Card(
              child: InkWell(
                borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
                onTap: onTap,
                child: Padding(
                  padding: const EdgeInsets.all(AppDimensions.spacingSm),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              appointment.cliente,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const Icon(
                            Icons.chevron_right_rounded,
                            color: AppColors.primary,
                            size: 20,
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              appointment.servicoNome,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.bodyMedium,
                            ),
                          ),
                          const SizedBox(width: AppDimensions.spacingXs),
                          AppointmentStatusBadge(status: appointment.status),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
