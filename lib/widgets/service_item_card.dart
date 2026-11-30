import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../models/appointment_model.dart';
import '../models/service_model.dart';

/// Selo semântico colorido em formato pílula que representa o status de um atendimento.
///
/// Materializa o semáforo da Heurística 1 com contraste acessível WCAG 2.1 AA.
class AppointmentStatusBadge extends StatelessWidget {
  /// Cria um selo de status [AppointmentStatusBadge] para [status].
  const AppointmentStatusBadge({
    super.key,
    required this.status,
    this.showIcon = false,
  });

  /// Estado atual do agendamento exibido no selo.
  final AppointmentStatus status;

  /// Exibe ícone semântico opcional ao lado do rótulo.
  final bool showIcon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: status.backgroundColor,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showIcon) ...[
            Icon(
              status.icon,
              size: 14,
              color: status.foregroundColor,
            ),
            const SizedBox(width: 5),
          ],
          Flexible(
            child: Text(
              status.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: status.foregroundColor,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Cartão padronizado para exibição de serviços na Home, no Catálogo e nos Detalhes.
///
/// Mantém anatomia visual consistente entre rotas (Heurística 4), com monograma
/// por categoria, nome do serviço, prestador · duração, avaliação e preço.
class ServiceItemCard extends StatelessWidget {
  /// Cria um cartão de serviço [ServiceItemCard].
  const ServiceItemCard({
    super.key,
    required this.service,
    this.onTap,
    this.onBookPressed,
    this.actionLabel = 'Agendar',
    this.compact = false,
    this.availability,
  });

  /// Versão do catálogo, com o próximo horário disponível no rodapé.
  const ServiceItemCard.catalog({
    super.key,
    required this.service,
    required String this.availability,
    required this.onTap,
  })  : compact = true,
        onBookPressed = null,
        actionLabel = 'Agendar';

  /// Serviço cujos dados serão apresentados no cartão.
  final ServiceModel service;

  /// Callback executado ao tocar no corpo do cartão.
  final VoidCallback? onTap;

  /// Callback executado ao pressionar o botão de ação, quando exibido.
  final VoidCallback? onBookPressed;

  /// Rótulo do botão de ação exibido quando [onBookPressed] é fornecido.
  final String actionLabel;

  /// Indica se o cartão deve omitir a descrição longa para uso compacto.
  final bool compact;

  /// Rótulo opcional do próximo horário disponível exibido no rodapé.
  final String? availability;

  String _buildInitials() {
    return service.prestadorNome
        .split(' • ')
        .first
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .take(2)
        .map((word) => word.characters.first.toUpperCase())
        .join();
  }

  Color _monogramBackground() {
    return switch (service.categoria) {
      ServiceCategory.cabelo => const Color(0xFFEAF2FF),
      ServiceCategory.barba => AppColors.warningContainer,
      ServiceCategory.estetica => AppColors.secondaryContainer,
    };
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppDimensions.spacingSm),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  ExcludeSemantics(
                    child: Container(
                      width: 48,
                      height: 48,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: _monogramBackground(),
                        borderRadius: BorderRadius.circular(
                          AppDimensions.controlRadius,
                        ),
                      ),
                      child: Text(
                        _buildInitials(),
                        style: textTheme.titleLarge?.copyWith(
                          color: AppColors.primaryDark,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          service.nome,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${service.prestadorNome} · ${service.duracaoFormatada}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppDimensions.spacingXs),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.star_rounded,
                        size: 16,
                        color: AppColors.warning,
                      ),
                      const SizedBox(width: 2),
                      Text(
                        service.avaliacao.toStringAsFixed(1),
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.onSurface,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              if (!compact && service.descricao.isNotEmpty) ...[
                const SizedBox(height: AppDimensions.spacingXs),
                Text(
                  service.descricao,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall,
                ),
              ],
              const SizedBox(height: 12),
              Row(
                children: [
                  Text(
                    service.precoFormatado,
                    style: textTheme.titleMedium?.copyWith(
                      color: AppColors.onSurface,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: AppDimensions.spacingXs),
                  if (availability != null)
                    Expanded(
                      child: Text(
                        availability!,
                        textAlign: TextAlign.end,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodyLarge?.copyWith(
                          color: AppColors.primaryDark,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    )
                  else
                    const Spacer(),
                  if (onBookPressed != null) ...[
                    const SizedBox(width: AppDimensions.spacingXs),
                    FilledButton(
                      onPressed: onBookPressed,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(
                          104,
                          AppDimensions.minTouchTarget,
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                      ),
                      child: Text(actionLabel),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
