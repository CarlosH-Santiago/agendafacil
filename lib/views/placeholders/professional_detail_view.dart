import 'package:flutter/material.dart';

import '../../core/routes.dart';
import '../../core/theme.dart';
import '../../models/service_model.dart';
import '../../state/app_state.dart';
import 'placeholder_screen_scaffold.dart';

/// Tela 6 — Detalhes do Profissional e do Estúdio.
///
/// Exibe banner contextual por categoria, dados do especialista, endereço,
/// procedimento selecionado, destaque do próximo horário disponível e avaliações.
class ProfessionalDetailView extends StatelessWidget {
  /// Cria a tela [ProfessionalDetailView].
  const ProfessionalDetailView({super.key});

  List<({IconData icon, String title, String subtitle})> _portfolioForCategory(
    ServiceCategory category,
  ) {
    switch (category) {
      case ServiceCategory.cabelo:
        return const [
          (
            icon: Icons.content_cut_rounded,
            title: 'Acabamento Navalhado',
            subtitle: 'Precisão e simetria',
          ),
          (
            icon: Icons.auto_awesome_rounded,
            title: 'Visagismo Personalizado',
            subtitle: 'Corte sob medida',
          ),
          (
            icon: Icons.water_drop_outlined,
            title: 'Lavagem & Finalização',
            subtitle: 'Produtos profissionais',
          ),
        ];
      case ServiceCategory.barba:
        return const [
          (
            icon: Icons.face_retouching_natural_rounded,
            title: 'Barboterapia Quente',
            subtitle: 'Toalha quente e óleos',
          ),
          (
            icon: Icons.content_cut_rounded,
            title: 'Alinhamento Preciso',
            subtitle: 'Contorno na navalha',
          ),
          (
            icon: Icons.spa_outlined,
            title: 'Hidratação Calmante',
            subtitle: 'Pós-barba suavizante',
          ),
        ];
      case ServiceCategory.estetica:
        return const [
          (
            icon: Icons.spa_rounded,
            title: 'Protocolo Facial',
            subtitle: 'Higienização profunda',
          ),
          (
            icon: Icons.face_rounded,
            title: 'Design de Sobrancelha',
            subtitle: 'Simetria natural',
          ),
          (
            icon: Icons.verified_outlined,
            title: 'Ambiente Esterilizado',
            subtitle: 'Materiais descartáveis',
          ),
        ];
    }
  }

  IconData _heroIconForCategory(ServiceCategory category) {
    return switch (category) {
      ServiceCategory.cabelo => Icons.content_cut_rounded,
      ServiceCategory.barba => Icons.face_retouching_natural_rounded,
      ServiceCategory.estetica => Icons.spa_rounded,
    };
  }

  @override
  Widget build(BuildContext context) {
    final appState = AppStateScope.of(context);
    final service = appState.selectedService ?? appState.services.first;
    final textTheme = Theme.of(context).textTheme;
    final nextSlotHour = appState.proximoHorarioDisponivelLabel ?? '10:30';
    final selectedDate = appState.selectedDate;
    final formattedDate =
        '${selectedDate.day.toString().padLeft(2, '0')}/${selectedDate.month.toString().padLeft(2, '0')}';

    final userReviews = appState.appointments
        .where((apt) => apt.avaliacaoEstrelas != null)
        .toList(growable: false);
    final portfolio = _portfolioForCategory(service.categoria);

    return PlaceholderScreenScaffold(
      screenNumber: 6,
      title: 'Profissional',
      description:
          'Apresenta perfil do estabelecimento, procedimento selecionado, próximo horário disponível e avaliações.',
      primaryActionLabel: 'Ver todos os horários',
      primaryRoute: AppRoutes.slotSelector,
      showHomeShortcut: true,
      bodyContent: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 112,
            padding: const EdgeInsets.all(AppDimensions.spacingSm),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF1557B0), Color(0xFF1A73E8)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
            ),
            child: Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: Colors.white.withAlpha(36),
                    borderRadius:
                        BorderRadius.circular(AppDimensions.controlRadius),
                  ),
                  child: Icon(
                    _heroIconForCategory(service.categoria),
                    color: Colors.white,
                    size: 30,
                  ),
                ),
                const SizedBox(width: AppDimensions.spacingSm),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        service.prestadorNome,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleLarge?.copyWith(
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${service.especialidade} • ${service.categoria.label}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodyMedium?.copyWith(
                          color: Colors.white.withAlpha(230),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppDimensions.spacingSm),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppDimensions.spacingSm),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.star_rounded,
                        size: 18,
                        color: AppColors.warning,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          '${service.avaliacao.toStringAsFixed(1)} (${service.totalAvaliacoes} avaliações)',
                          style: textTheme.bodyLarge?.copyWith(
                            color: AppColors.primaryDark,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppDimensions.spacingXs),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        size: 18,
                        color: AppColors.onSurfaceVariant,
                      ),
                      const SizedBox(width: AppDimensions.spacingXs),
                      Expanded(
                        child: Text(
                          service.enderecoEstudio,
                          style: textTheme.bodyMedium,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppDimensions.spacingXs),
                  Row(
                    children: [
                      const Icon(
                        Icons.verified_user_outlined,
                        size: 18,
                        color: AppColors.successForeground,
                      ),
                      const SizedBox(width: AppDimensions.spacingXs),
                      Expanded(
                        child: Text(
                          'Cancelamento grátis até ${appState.janelaCancelamentoHoras}h antes do atendimento',
                          style: textTheme.bodySmall,
                        ),
                      ),
                    ],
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
                    service.nome,
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (service.descricao.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(service.descricao, style: textTheme.bodyMedium),
                  ],
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          service.duracaoFormatada,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodyMedium,
                        ),
                      ),
                      const SizedBox(width: AppDimensions.spacingXs),
                      Text(
                        service.precoFormatado,
                        style: textTheme.titleMedium?.copyWith(
                          color: AppColors.onSurface,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppDimensions.spacingSm),
          Container(
            padding: const EdgeInsets.all(AppDimensions.spacingSm),
            decoration: BoxDecoration(
              color: const Color(0xFFEAF2FF),
              borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
              border: Border.all(color: AppColors.primaryContainer),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Próximo horário disponível',
                  style: textTheme.titleMedium?.copyWith(
                    color: AppColors.primaryDark,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Disponível em $formattedDate, às $nextSlotHour.',
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.onSurface,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppDimensions.spacingSm),
          Text(
            'Destaques do atendimento',
            style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: AppDimensions.spacingXs),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (var i = 0; i < portfolio.length; i++) ...[
                  if (i > 0) const SizedBox(width: AppDimensions.spacingXs),
                  _PortfolioTile(
                    icon: portfolio[i].icon,
                    title: portfolio[i].title,
                    subtitle: portfolio[i].subtitle,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppDimensions.spacingSm),
          Text(
            'Avaliações recentes',
            style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: AppDimensions.spacingXs),
          if (userReviews.isNotEmpty)
            ...userReviews.map(
              (apt) => Padding(
                padding: const EdgeInsets.only(bottom: AppDimensions.spacingXs),
                child: _ReviewCard(
                  author: apt.cliente,
                  stars: apt.avaliacaoEstrelas ?? 5,
                  comment: (apt.comentarioAvaliacao ?? '').isEmpty
                      ? 'Atendimento avaliado pelo cliente.'
                      : apt.comentarioAvaliacao!,
                ),
              ),
            ),
          const _ReviewCard(
            author: 'Rafael M.',
            stars: 5,
            comment: 'Atendimento no horário e excelente cuidado nos detalhes.',
          ),
        ],
      ),
    );
  }
}

class _PortfolioTile extends StatelessWidget {
  const _PortfolioTile({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      width: 164,
      padding: const EdgeInsets.all(AppDimensions.spacingSm),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
        border: Border.all(color: AppColors.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.primaryContainer,
              borderRadius: BorderRadius.circular(AppDimensions.controlRadius),
            ),
            child: Icon(icon, color: AppColors.primaryDark),
          ),
          const SizedBox(height: AppDimensions.spacingXs),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _ReviewCard extends StatelessWidget {
  const _ReviewCard({
    required this.author,
    required this.stars,
    required this.comment,
  });

  final String author;
  final int stars;
  final String comment;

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
                  child: Text(
                    author,
                    style: textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(
                    5,
                    (index) => Icon(
                      index < stars
                          ? Icons.star_rounded
                          : Icons.star_border_rounded,
                      size: 16,
                      color: AppColors.warning,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(comment, style: textTheme.bodyMedium),
          ],
        ),
      ),
    );
  }
}
