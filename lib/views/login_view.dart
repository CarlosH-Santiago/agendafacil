import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/routes.dart';
import '../core/theme.dart';
import '../state/app_state.dart';
import '../widgets/primary_cta_button.dart';

/// Tela 2 — Login progressivo com destaque para entrada imediata como visitante.
///
/// Materializa o acesso sem cadastro obrigatório (opt-out login), inclui botão
/// explícito de retorno à Tela 1 (Heurística 3), seletor bilateral acessível
/// e atalho discreto para contas de demonstração.
class LoginView extends StatefulWidget {
  /// Cria a tela de autenticação progressiva [LoginView].
  const LoginView({super.key});

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  UserProfile _selectedProfile = UserProfile.cliente;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _handleBackToSplash() {
    HapticFeedback.selectionClick();
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
    } else {
      navigator.pushReplacementNamed(AppRoutes.splash);
    }
  }

  void _enterAsGuest() {
    HapticFeedback.selectionClick();
    final appState = AppStateScope.read(context);
    appState.entrarComoVisitante();
    Navigator.of(context).pushReplacementNamed(AppRoutes.homeCustomer);
  }

  void _applyTestAccount(TestAccount account) {
    HapticFeedback.selectionClick();
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    setState(() {
      _selectedProfile = account.perfil;
      _emailController.text = account.email;
      _passwordController.text = account.senha;
    });
  }

  void _openDemoAccountsSheet() {
    HapticFeedback.selectionClick();
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
        final textTheme = Theme.of(context).textTheme;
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
                  'Contas de demonstração',
                  style: textTheme.titleLarge,
                ),
                const SizedBox(height: 4),
                Text(
                  'Preencha as credenciais de teste em 1 toque (senha: 123456).',
                  style: textTheme.bodyMedium,
                ),
                const SizedBox(height: AppDimensions.spacingSm),
                ...AppState.contasTeste.map(
                  (account) => Padding(
                    padding: const EdgeInsets.only(bottom: AppDimensions.spacingXs),
                    child: Card(
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: AppColors.primaryContainer,
                          foregroundColor: AppColors.primaryDark,
                          child: Icon(
                            account.perfil == UserProfile.prestador
                                ? Icons.storefront_outlined
                                : Icons.person_outline_rounded,
                          ),
                        ),
                        title: Text(
                          account.rotulo,
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(account.email),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () {
                          Navigator.of(sheetContext).pop();
                          _applyTestAccount(account);
                        },
                      ),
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

  void _submitCredentials() {
    HapticFeedback.selectionClick();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final appState = AppStateScope.read(context);
    final authenticated = appState.autenticarComCredenciais(
      _emailController.text,
      _passwordController.text,
      perfil: _selectedProfile,
    );

    if (!authenticated) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            backgroundColor: AppColors.error,
            content: Text(
              'Senha incorreta para a conta de teste. Use 123456.',
            ),
          ),
        );
      return;
    }

    if (_selectedProfile == UserProfile.prestador) {
      Navigator.of(context).pushNamedAndRemoveUntil(
        AppRoutes.providerTimeline,
        (route) => false,
      );
      return;
    }

    Navigator.of(context).pushReplacementNamed(AppRoutes.homeCustomer);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Voltar para boas-vindas',
          constraints: const BoxConstraints(
            minWidth: AppDimensions.minTouchTarget,
            minHeight: AppDimensions.minTouchTarget,
          ),
          onPressed: _handleBackToSplash,
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: const Text('Bem-vindo ao AgendaFácil'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppDimensions.screenPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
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
                      'Explore como visitante',
                      style: textTheme.titleMedium?.copyWith(
                        color: AppColors.onSurface,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Veja serviços, preços e horários disponíveis antes de entrar na sua conta.',
                      style: textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppDimensions.spacingMd),
              Text(
                'Já tem uma conta?',
                style: textTheme.titleLarge,
              ),
              const SizedBox(height: AppDimensions.spacingSm),
              SegmentedButton<UserProfile>(
                style: SegmentedButton.styleFrom(
                  minimumSize: const Size(
                    AppDimensions.minTouchTarget,
                    AppDimensions.minTouchTarget,
                  ),
                  tapTargetSize: MaterialTapTargetSize.padded,
                ),
                segments: const [
                  ButtonSegment<UserProfile>(
                    value: UserProfile.cliente,
                    icon: Icon(Icons.person_outline_rounded),
                    label: Text('Sou Cliente'),
                  ),
                  ButtonSegment<UserProfile>(
                    value: UserProfile.prestador,
                    icon: Icon(Icons.storefront_outlined),
                    label: Text('Sou Prestador'),
                  ),
                ],
                selected: {_selectedProfile},
                onSelectionChanged: (selection) {
                  HapticFeedback.selectionClick();
                  setState(() {
                    _selectedProfile = selection.first;
                  });
                },
              ),
              const SizedBox(height: AppDimensions.spacingSm),
              Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'E-mail',
                        hintText: 'voce@exemplo.com',
                        prefixIcon: Icon(Icons.email_outlined),
                      ),
                      validator: (value) {
                        final text = value?.trim() ?? '';
                        if (text.isEmpty) {
                          return 'Informe seu e-mail para continuar.';
                        }
                        if (!text.contains('@') || !text.contains('.')) {
                          return 'Digite um endereço de e-mail válido.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: AppDimensions.spacingSm),
                    TextFormField(
                      controller: _passwordController,
                      obscureText: _obscurePassword,
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) => _submitCredentials(),
                      decoration: InputDecoration(
                        labelText: 'Senha',
                        hintText: 'Digite sua senha',
                        prefixIcon: const Icon(Icons.lock_outline_rounded),
                        suffixIcon: IconButton(
                          tooltip: _obscurePassword
                              ? 'Mostrar senha'
                              : 'Ocultar senha',
                          constraints: const BoxConstraints(
                            minWidth: AppDimensions.minTouchTarget,
                            minHeight: AppDimensions.minTouchTarget,
                          ),
                          onPressed: () {
                            HapticFeedback.selectionClick();
                            setState(() {
                              _obscurePassword = !_obscurePassword;
                            });
                          },
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                        ),
                      ),
                      validator: (value) {
                        if ((value ?? '').length < 4) {
                          return 'A senha precisa ter pelo menos 4 caracteres.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: AppDimensions.spacingXs),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: _openDemoAccountsSheet,
                        icon: const Icon(Icons.badge_outlined, size: 18),
                        label: const Text('Contas de demonstração'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: ThumbZoneBottomBar(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PrimaryCtaButton(
              label: 'Entrar como Visitante',
              onPressed: _enterAsGuest,
            ),
            const SizedBox(height: AppDimensions.spacingXs),
            PrimaryCtaButton(
              label: _selectedProfile == UserProfile.prestador
                  ? 'Entrar como Prestador'
                  : 'Entrar com E-mail',
              isOutlined: true,
              onPressed: _submitCredentials,
            ),
          ],
        ),
      ),
    );
  }
}
