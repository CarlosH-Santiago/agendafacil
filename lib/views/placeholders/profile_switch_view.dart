import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/routes.dart';
import '../../core/theme.dart';
import '../../state/app_state.dart';
import '../../widgets/agenda_bottom_nav.dart';
import '../../widgets/primary_cta_button.dart';

/// Tela 4 — Perfil e Alternância Instantânea de Modo (Cliente ⇄ Prestador).
///
/// Exibe dados da conta atual, opção de identificação progressiva para
/// visitantes e chave limpa para comutar entre a Visão do Cliente e o Painel
/// do Prestador sem perda de contexto.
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
                ? 'Modo Prestador ativado.'
                : 'Visão do Cliente ativada.',
          ),
        ),
      );
  }

  Future<void> _openProgressiveUpgradeSheet(
    BuildContext context,
    AppState appState,
  ) async {
    HapticFeedback.selectionClick();
    final emailController = TextEditingController(text: appState.userEmail);
    final formKey = GlobalKey<FormState>();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) {
        final bottomInset = MediaQuery.of(sheetContext).viewInsets.bottom;
        return Padding(
          padding: EdgeInsets.fromLTRB(
            AppDimensions.screenPadding,
            4,
            AppDimensions.screenPadding,
            bottomInset + AppDimensions.spacingMd,
          ),
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Identificar conta',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 4),
                Text(
                  'Salve seu nome e histórico sem perder o agendamento atual.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: AppDimensions.spacingSm),
                TextFormField(
                  controller: emailController,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.done,
                  decoration: const InputDecoration(
                    labelText: 'Seu e-mail',
                    hintText: 'voce@exemplo.com',
                    prefixIcon: Icon(Icons.email_outlined),
                  ),
                  validator: (value) {
                    final text = value?.trim() ?? '';
                    if (text.isEmpty ||
                        !text.contains('@') ||
                        !text.contains('.')) {
                      return 'Informe um e-mail válido.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: AppDimensions.spacingSm),
                PrimaryCtaButton(
                  label: 'Salvar identificação',
                  icon: Icons.check_circle_outline_rounded,
                  onPressed: () {
                    if (!(formKey.currentState?.validate() ?? false)) return;
                    appState.autenticarComEmail(emailController.text);
                    Navigator.of(sheetContext).pop();
                    ScaffoldMessenger.of(context)
                      ..hideCurrentSnackBar()
                      ..showSnackBar(
                        SnackBar(
                          duration: const Duration(seconds: 2),
                          content: Text(
                            'Conta identificada como ${appState.userName}.',
                          ),
                        ),
                      );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );

    emailController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appState = AppStateScope.of(context);
    final textTheme = Theme.of(context).textTheme;
    final isProvider = appState.activeProfile == UserProfile.prestador;
    final canPop = Navigator.of(context).canPop();

    final initials = appState.userName
        .trim()
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .take(2)
        .map((word) => word.characters.first.toUpperCase())
        .join();
    final accountLabel = appState.isGuest
        ? 'Modo visitante • Sem cadastro obrigatório'
        : (appState.userEmail.isEmpty
            ? 'Conta de demonstração'
            : appState.userEmail);

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: canPop,
        titleSpacing: canPop ? 0 : AppDimensions.screenPadding,
        title: const Text('Perfil'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppDimensions.screenPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppDimensions.spacingSm),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: AppColors.primaryContainer,
                              borderRadius: BorderRadius.circular(
                                AppDimensions.controlRadius,
                              ),
                            ),
                            child: Text(
                              initials.isEmpty ? 'AF' : initials,
                              style: textTheme.titleMedium?.copyWith(
                                color: AppColors.primaryDark,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppDimensions.spacingSm),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  appState.userName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: textTheme.titleLarge,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  accountLabel,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (appState.isGuest) ...[
                        const SizedBox(height: AppDimensions.spacingXs),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
                            onPressed: () => _openProgressiveUpgradeSheet(
                              context,
                              appState,
                            ),
                            icon: const Icon(
                              Icons.person_add_alt_1_rounded,
                              size: 18,
                            ),
                            label: const Text('Identificar e-mail'),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppDimensions.spacingMd),
              Text(
                'Modo de uso',
                style: textTheme.titleLarge,
              ),
              const SizedBox(height: AppDimensions.spacingXs),
              _ProfileModeCard(
                title: 'Visão do cliente',
                subtitle: 'Busque serviços e acompanhe suas reservas.',
                icon: Icons.person_outline_rounded,
                selected: !isProvider,
                onTap: () => _switchProfile(
                  context,
                  appState,
                  UserProfile.cliente,
                ),
              ),
              const SizedBox(height: AppDimensions.spacingXs),
              _ProfileModeCard(
                title: 'Painel do prestador',
                subtitle: 'Gerencie sua agenda e suas políticas.',
                icon: Icons.calendar_view_day_outlined,
                selected: isProvider,
                onTap: () => _switchProfile(
                  context,
                  appState,
                  UserProfile.prestador,
                ),
              ),
              const SizedBox(height: AppDimensions.spacingMd),
              Text(
                'Atalhos rápidos',
                style: textTheme.titleLarge,
              ),
              const SizedBox(height: AppDimensions.spacingXs),
              if (isProvider) ...[
                _ProfileActionTile(
                  icon: Icons.calendar_today_outlined,
                  title: 'Agenda do prestador',
                  subtitle: '${appState.agendamentosAtivos.length} atendimentos ativos',
                  onTap: () => Navigator.of(context).pushNamedAndRemoveUntil(
                    AppRoutes.providerTimeline,
                    (route) => false,
                  ),
                ),
                const SizedBox(height: AppDimensions.spacingXs),
                _ProfileActionTile(
                  icon: Icons.tune_rounded,
                  title: 'Políticas da agenda',
                  subtitle:
                      'Cancelamento ${appState.janelaCancelamentoHoras}h • Tolerância ${appState.toleranciaAtrasoMinutos} min',
                  onTap: () => Navigator.of(context).pushNamedAndRemoveUntil(
                    AppRoutes.providerSettingsRules,
                    (route) => false,
                  ),
                ),
              ] else ...[
                _ProfileActionTile(
                  icon: Icons.receipt_long_outlined,
                  title: 'Minhas reservas',
                  subtitle: 'Veja próximos horários e histórico',
                  onTap: () => Navigator.of(context).pushNamedAndRemoveUntil(
                    AppRoutes.customerHistory,
                    (route) => false,
                  ),
                ),
                const SizedBox(height: AppDimensions.spacingXs),
                _ProfileActionTile(
                  icon: Icons.search_rounded,
                  title: 'Explorar serviços',
                  subtitle: '${appState.services.length} serviços disponíveis',
                  onTap: () =>
                      Navigator.of(context).pushNamed(AppRoutes.catalogServices),
                ),
              ],
              const SizedBox(height: AppDimensions.spacingXs),
              _ProfileActionTile(
                icon: Icons.login_rounded,
                title: 'Trocar conta',
                subtitle: 'Entrar com outro e-mail ou visitante',
                onTap: () => Navigator.of(context).pushNamedAndRemoveUntil(
                  AppRoutes.login,
                  (route) => false,
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: isProvider
          ? const AgendaBottomNav.provider(currentIndex: 2)
          : const AgendaBottomNav.customer(currentIndex: 2),
    );
  }
}

class _ProfileModeCard extends StatelessWidget {
  const _ProfileModeCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Material(
      color: selected ? const Color(0xFFEAF2FF) : AppColors.surface,
      borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(
            minHeight: AppDimensions.minTouchTarget,
          ),
          padding: const EdgeInsets.all(AppDimensions.spacingSm),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.outline,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: selected
                      ? AppColors.primaryContainer
                      : AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  icon,
                  color: selected ? AppColors.primaryDark : AppColors.onSurface,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: textTheme.titleMedium?.copyWith(
                        color: selected
                            ? AppColors.primaryDark
                            : AppColors.onSurface,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(subtitle, style: textTheme.bodySmall),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                selected
                    ? Icons.check_circle_rounded
                    : Icons.chevron_right_rounded,
                color: selected
                    ? AppColors.primary
                    : AppColors.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileActionTile extends StatelessWidget {
  const _ProfileActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: AppDimensions.minTouchTarget,
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppDimensions.spacingSm),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: const Color(0xFFEAF2FF),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    icon,
                    color: AppColors.primaryDark,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(subtitle, style: textTheme.bodySmall),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
