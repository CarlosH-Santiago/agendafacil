import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/routes.dart';
import '../../core/theme.dart';
import '../../state/app_state.dart';
import '../../widgets/agenda_bottom_nav.dart';
import '../../widgets/primary_cta_button.dart';
import '../../widgets/service_item_card.dart';

typedef _CatalogFilters = ({int maxPrice, int maxDuration, int minRating});

const _noFilters = (maxPrice: 0, maxDuration: 0, minRating: 0);
const _highlight = Color(0xFFEAF2FF);
const _weekdays = ['Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sáb', 'Dom'];

/// Tela 05 — Catálogo e busca de serviços com filtros avançados (05A).
class CatalogServicesView extends StatefulWidget {
  /// Cria a tela [CatalogServicesView].
  const CatalogServicesView({super.key});

  @override
  State<CatalogServicesView> createState() => _CatalogServicesViewState();
}

class _CatalogServicesViewState extends State<CatalogServicesView> {
  late final TextEditingController _search;
  _CatalogFilters _filters = _noFilters;

  @override
  void initState() {
    super.initState();
    _search =
        TextEditingController(text: AppStateScope.read(context).searchQuery);
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _openFilters() async {
    FocusScope.of(context).unfocus();
    final updated = await showModalBottomSheet<_CatalogFilters>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      clipBehavior: Clip.antiAlias,
      builder: (_) => FractionallySizedBox(
        heightFactor: 0.85,
        child: _CatalogFiltersView(initial: _filters),
      ),
    );
    if (!mounted || updated == null) return;
    setState(() => _filters = updated);
  }

  String _availability(AppState appState) {
    final date = appState.selectedDate;
    final day = _weekdays[date.weekday - 1];
    final dayNumber = date.day;
    for (final slot in appState.timeSlots) {
      if (slot.status == SlotStatus.disponivel) {
        return '$day, $dayNumber · ${slot.hora}';
      }
    }
    return 'Sem horário neste dia';
  }

  @override
  Widget build(BuildContext context) {
    final appState = AppStateScope.of(context);
    final textTheme = Theme.of(context).textTheme;
    final navigator = Navigator.of(context);
    final canPop = navigator.canPop();

    final services = appState.servicesMatching(_search.text).where(
          (service) =>
              (_filters.maxPrice == 0 || service.preco <= _filters.maxPrice) &&
              (_filters.maxDuration == 0 ||
                  service.duracaoMinutos <= _filters.maxDuration) &&
              (_filters.minRating == 0 ||
                  service.avaliacao >= _filters.minRating),
        );
    final availability = _availability(appState);

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: canPop,
        leading: canPop
            ? IconButton(
                tooltip: 'Voltar',
                constraints: const BoxConstraints(
                  minWidth: AppDimensions.minTouchTarget,
                  minHeight: AppDimensions.minTouchTarget,
                ),
                onPressed: () {
                  HapticFeedback.selectionClick();
                  navigator.pop();
                },
                icon: const Icon(Icons.arrow_back_rounded),
              )
            : null,
        titleSpacing: canPop ? 0 : AppDimensions.screenPadding,
        title: const Text('Explorar serviços'),
      ),
      body: SafeArea(
        bottom: false,
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.all(AppDimensions.screenPadding),
          children: [
            TextField(
              controller: _search,
              style: textTheme.bodyLarge,
              textInputAction: TextInputAction.search,
              onChanged: (value) {
                appState.atualizarBusca(value);
                setState(() {});
              },
              decoration: InputDecoration(
                hintText: 'Buscar serviço ou profissional',
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: AppDimensions.spacingSm,
                  vertical: 16,
                ),
                prefixIcon:
                    const Icon(Icons.search, color: AppColors.primaryDark),
                suffixIcon: _search.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Limpar busca',
                        constraints: const BoxConstraints(
                          minWidth: AppDimensions.minTouchTarget,
                          minHeight: AppDimensions.minTouchTarget,
                        ),
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          _search.clear();
                          appState.atualizarBusca('');
                          setState(() {});
                        },
                      ),
              ),
            ),
            const SizedBox(height: AppDimensions.spacingSm),
            Wrap(
              spacing: AppDimensions.spacingXs,
              runSpacing: AppDimensions.spacingXs,
              children: [
                for (final (label, width, value) in [
                  ('Preço', 100.0, _filters.maxPrice),
                  ('Duração', 108.0, _filters.maxDuration),
                  ('Avaliação', 120.0, _filters.minRating),
                ])
                  OutlinedButton(
                    onPressed: _openFilters,
                    style: OutlinedButton.styleFrom(
                      minimumSize: Size(width, AppDimensions.minTouchTarget),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      textStyle: textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                      backgroundColor:
                          value == 0 ? AppColors.surface : _highlight,
                      foregroundColor: value == 0
                          ? AppColors.onSurfaceVariant
                          : AppColors.primaryDark,
                      side: BorderSide(
                        color: value == 0
                            ? AppColors.outline
                            : AppColors.primaryDark,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(label),
                        const Icon(Icons.arrow_drop_down, size: 18),
                      ],
                    ),
                  ),
              ],
            ),
            if (appState.selectedCategory case final category?) ...[
              const SizedBox(height: AppDimensions.spacingXs),
              Align(
                alignment: Alignment.centerLeft,
                child: InputChip(
                  label: Text(category.label),
                  deleteButtonTooltipMessage: 'Remover categoria',
                  onDeleted: () => appState.selecionarCategoria(null),
                ),
              ),
            ],
            const SizedBox(height: AppDimensions.spacingSm),
            Text('Serviços disponíveis', style: textTheme.titleLarge),
            const SizedBox(height: AppDimensions.spacingSm),
            if (services.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppDimensions.spacingSm),
                  child: Column(
                    children: [
                      const Text('Nenhum serviço encontrado.'),
                      const SizedBox(height: 4),
                      TextButton(
                        onPressed: () {
                          appState.selecionarCategoria(null);
                          appState.atualizarBusca('');
                          setState(() {
                            _search.clear();
                            _filters = _noFilters;
                          });
                        },
                        child: const Text('Limpar busca e filtros'),
                      ),
                    ],
                  ),
                ),
              )
            else
              for (final service in services)
                Padding(
                  padding:
                      const EdgeInsets.only(bottom: AppDimensions.spacingSm),
                  child: ServiceItemCard.catalog(
                    service: service,
                    availability: availability,
                    onTap: () {
                      FocusScope.of(context).unfocus();
                      appState.selecionarServico(service);
                      navigator.pushNamed(AppRoutes.professionalDetail);
                    },
                  ),
                ),
          ],
        ),
      ),
      bottomNavigationBar: const AgendaBottomNav.customer(currentIndex: 0),
    );
  }
}

class _CatalogFiltersView extends StatefulWidget {
  const _CatalogFiltersView({required this.initial});

  final _CatalogFilters initial;

  @override
  State<_CatalogFiltersView> createState() => _CatalogFiltersViewState();
}

class _CatalogFiltersViewState extends State<_CatalogFiltersView> {
  late int _maxPrice = widget.initial.maxPrice;
  late int _maxDuration = widget.initial.maxDuration;
  late int _minRating = widget.initial.minRating;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Filtrar serviços'),
        leading: const CloseButton(),
        actions: [
          TextButton(
            onPressed: () {
              setState(() {
                _maxPrice = 0;
                _maxDuration = 0;
                _minRating = 0;
              });
            },
            child: const Text('Limpar'),
          ),
          const SizedBox(width: AppDimensions.spacingXs),
        ],
      ),
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.all(AppDimensions.screenPadding),
          children: [
            _FilterField(
              title: 'Faixa de preço',
              value: _maxPrice,
              options: const {
                0: 'Qualquer preço',
                40: r'Até R$ 40,00',
                60: r'Até R$ 60,00',
                100: r'Até R$ 100,00',
              },
              onChanged: (value) => setState(() => _maxPrice = value),
            ),
            const SizedBox(height: AppDimensions.spacingSm),
            _FilterField(
              title: 'Duração',
              value: _maxDuration,
              options: const {
                0: 'Qualquer duração',
                30: 'Até 30 min',
                45: 'Até 45 min',
                60: 'Até 60 min',
              },
              onChanged: (value) => setState(() => _maxDuration = value),
            ),
            const SizedBox(height: AppDimensions.spacingSm),
            _FilterField(
              title: 'Avaliação',
              value: _minRating,
              options: const {
                0: 'Qualquer avaliação',
                3: '3 estrelas ou mais',
                4: '4 estrelas ou mais',
                5: '5 estrelas',
              },
              onChanged: (value) => setState(() => _minRating = value),
            ),
          ],
        ),
      ),
      bottomNavigationBar: ThumbZoneBottomBar(
        child: PrimaryCtaButton(
          label: 'Aplicar filtros',
          onPressed: () => Navigator.of(context).pop<_CatalogFilters>((
            maxPrice: _maxPrice,
            maxDuration: _maxDuration,
            minRating: _minRating,
          )),
        ),
      ),
    );
  }
}

class _FilterField extends StatelessWidget {
  const _FilterField({
    required this.title,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final String title;
  final int value;
  final Map<int, String> options;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.bodyLarge),
        const SizedBox(height: 6),
        Semantics(
          label: title,
          child: DropdownButtonFormField<int>(
            value: value,
            isExpanded: true,
            items: [
              for (final option in options.entries)
                DropdownMenuItem(value: option.key, child: Text(option.value)),
            ],
            onChanged: (selected) {
              if (selected != null) onChanged(selected);
            },
          ),
        ),
      ],
    );
  }
}
