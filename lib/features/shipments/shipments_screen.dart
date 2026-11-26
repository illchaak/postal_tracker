import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/data/mock_data.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_dropdown.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/page_header.dart';
import '../../core/widgets/status_badge.dart';
import '../../models/shipment.dart';
import '../../models/shipment_status.dart';
import '../../state/shipments_provider.dart';
import 'shipment_details_screen.dart';
import 'shipment_form_screen.dart';

/// Список відправлень (FR5) з пошуком і фільтрами (FR6).
/// Побудований на CustomScrollView зі сліверами: заголовок і фільтри —
/// SliverToBoxAdapter, таблиця — SliverList, картки — SliverGrid.
/// Дані приходять із Cloud Firestore через ShipmentsProvider,
/// там же зберігаються пошук, фільтри і сортування.
class ShipmentsScreen extends StatefulWidget {
  const ShipmentsScreen({super.key});

  @override
  State<ShipmentsScreen> createState() => _ShipmentsScreenState();
}

class _ShipmentsScreenState extends State<ShipmentsScreen> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    // Поле пошуку показує запит, збережений у провайдері.
    _searchController = TextEditingController(text: context.read<ShipmentsProvider>().query);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _clearFilters(ShipmentsProvider provider) {
    _searchController.clear();
    provider.clearFilters();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ShipmentsProvider>(
      builder: (context, provider, _) {
        final shipments = provider.visibleShipments;
        const side = EdgeInsets.symmetric(horizontal: AppSpacing.xLarge);

        return CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.xLarge, AppSpacing.xLarge, AppSpacing.xLarge, 0),
              sliver: SliverToBoxAdapter(child: _buildHeader(context, provider, shipments.length)),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.medium)),
            if (provider.isLoading)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(child: CircularProgressIndicator()),
              )
            else if (provider.status == LoadStatus.failure)
              SliverFillRemaining(
                hasScrollBody: false,
                child: _MessageState(
                  icon: Icons.cloud_off_outlined,
                  text: provider.loadError!,
                  actionLabel: 'Спробувати ще раз',
                  onAction: () => provider.load(force: true),
                ),
              )
            else if (shipments.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: provider.hasFilters
                    ? _MessageState(
                        icon: Icons.search_off,
                        text: 'За вибраними умовами посилок не знайдено',
                        actionLabel: 'Скинути фільтри',
                        onAction: () => _clearFilters(provider),
                      )
                    // Новий акаунт: у Firestore ще немає посилок.
                    : _MessageState(
                        icon: Icons.inventory_2_outlined,
                        text: 'Посилок поки немає. Додайте першу\nабо завантажте тестові посилки в Firestore.',
                        actionLabel: provider.isSaving ? 'Додавання…' : 'Додати тестові посилки',
                        onAction: provider.isSaving ? null : provider.addDemoShipments,
                      ),
              )
            else if (provider.isGridView)
              SliverPadding(
                padding: side,
                sliver: SliverGrid.builder(
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 320,
                    mainAxisExtent: 178,
                    crossAxisSpacing: AppSpacing.medium,
                    mainAxisSpacing: AppSpacing.medium,
                  ),
                  itemCount: shipments.length,
                  itemBuilder: (context, index) => _ShipmentCard(shipment: shipments[index]),
                ),
              )
            else
              SliverPadding(
                padding: side,
                sliver: DecoratedSliver(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(AppSpacing.radius),
                    border: Border.all(color: AppColors.border),
                  ),
                  sliver: SliverMainAxisGroup(
                    slivers: [
                      const SliverToBoxAdapter(child: _TableHeader()),
                      // SliverList.builder будує лише видимі рядки.
                      SliverList.builder(
                        itemCount: shipments.length,
                        itemBuilder: (context, index) => _ShipmentRow(
                          shipment: shipments[index],
                          isLast: index == shipments.length - 1,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.xLarge)),
          ],
        );
      },
    );
  }

  Widget _buildHeader(BuildContext context, ShipmentsProvider provider, int visibleCount) {
    final total = provider.all.length;
    final subtitle = provider.isLoading
        ? 'Завантаження…'
        : provider.hasFilters
            ? 'Знайдено $visibleCount з $total відправлень'
            : '$total відправлень';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeader(
          title: 'Посилки',
          subtitle: subtitle,
          action: AppButton(
            label: 'Нова посилка',
            icon: Icons.add,
            onPressed: () => ShipmentFormScreen.open(context),
          ),
        ),
        const SizedBox(height: AppSpacing.large),
        Wrap(
          spacing: AppSpacing.medium,
          runSpacing: AppSpacing.medium,
          crossAxisAlignment: WrapCrossAlignment.end,
          children: [
            SizedBox(
              width: 260,
              child: AppTextField(
                label: 'Пошук',
                hint: 'Назва або номер ТТН',
                prefixIcon: Icons.search,
                controller: _searchController,
                onChanged: provider.setQuery,
              ),
            ),
            SizedBox(
              width: 170,
              child: AppDropdown<ShipmentStatus?>(
                // Новий ключ — dropdown показує значення після «Скинути фільтри».
                key: ValueKey('status-${provider.statusFilter}'),
                label: 'Статус',
                value: provider.statusFilter,
                items: const [null, ...ShipmentStatus.values],
                itemLabel: (status) => status?.label ?? 'Усі статуси',
                onChanged: provider.setStatusFilter,
              ),
            ),
            SizedBox(
              width: 150,
              child: AppDropdown<bool?>(
                key: ValueKey('direction-${provider.incomingFilter}'),
                label: 'Напрямок',
                value: provider.incomingFilter,
                items: const [null, true, false],
                itemLabel: (incoming) => switch (incoming) {
                  null => 'Усі',
                  true => 'Вхідні',
                  false => 'Вихідні',
                },
                onChanged: provider.setIncomingFilter,
              ),
            ),
            SizedBox(
              width: 170,
              child: AppDropdown<String?>(
                key: ValueKey('carrier-${provider.carrierFilter}'),
                label: 'Перевізник',
                value: provider.carrierFilter,
                items: const [null, ...MockData.carriers],
                itemLabel: (carrier) => carrier ?? 'Усі перевізники',
                onChanged: provider.setCarrierFilter,
              ),
            ),
            SizedBox(
              width: 190,
              child: AppDropdown<ShipmentSort>(
                label: 'Сортування',
                value: provider.sort,
                items: ShipmentSort.values,
                itemLabel: (sort) => sort.label,
                onChanged: (sort) {
                  if (sort != null) provider.setSort(sort);
                },
              ),
            ),
            // Перемикач вигляду: таблиця (SliverList) або картки (SliverGrid).
            SegmentedButton<bool>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: false, icon: Icon(Icons.view_list_outlined), tooltip: 'Список'),
                ButtonSegment(value: true, icon: Icon(Icons.grid_view_outlined), tooltip: 'Картки'),
              ],
              selected: {provider.isGridView},
              onSelectionChanged: (selection) => provider.setGridView(selection.first),
            ),
            if (provider.hasFilters)
              TextButton.icon(
                onPressed: () => _clearFilters(provider),
                icon: const Icon(Icons.close, size: 16),
                label: const Text('Скинути фільтри'),
              ),
          ],
        ),
      ],
    );
  }
}

/// Порожній стан або помилка з кнопкою дії.
class _MessageState extends StatelessWidget {
  const _MessageState({required this.icon, required this.text, this.actionLabel, this.onAction});

  final IconData icon;
  final String text;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 40, color: AppColors.textHint),
          const SizedBox(height: AppSpacing.normal),
          Text(text, style: Theme.of(context).textTheme.bodyLarge, textAlign: TextAlign.center),
          if (actionLabel != null) ...[
            const SizedBox(height: AppSpacing.medium),
            AppButton(label: actionLabel!, variant: AppButtonVariant.secondary, onPressed: onAction),
          ],
        ],
      ),
    );
  }
}

const List<(String, int)> _columns = [
  ('Назва', 4),
  ('Номер ТТН', 3),
  ('Перевізник', 2),
  ('Напрямок', 2),
  ('Статус', 2),
  ('Очікується', 2),
];

class _TableHeader extends StatelessWidget {
  const _TableHeader();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: const BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppSpacing.radius)),
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          for (final (title, flex) in _columns)
            Expanded(
              flex: flex,
              child: Text(
                title,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
            ),
        ],
      ),
    );
  }
}

/// Рядок таблиці посилок. Клік відкриває деталі (FR7).
class _ShipmentRow extends StatelessWidget {
  const _ShipmentRow({required this.shipment, required this.isLast});

  final Shipment shipment;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return InkWell(
      onTap: () => ShipmentDetailsScreen.open(context, shipment),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        decoration: BoxDecoration(
          border: isLast ? null : const Border(bottom: BorderSide(color: Color(0xFFEFEFF2))),
        ),
        child: Row(
          children: [
            Expanded(
              flex: 4,
              child: Text(
                shipment.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
            ),
            Expanded(flex: 3, child: Text(shipment.trackingNumber, style: textTheme.bodyMedium)),
            Expanded(flex: 2, child: Text(shipment.carrier, style: textTheme.bodyMedium)),
            Expanded(
              flex: 2,
              child: Text(
                shipment.direction,
                style: textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
              ),
            ),
            Expanded(
              flex: 2,
              child: Align(
                alignment: Alignment.centerLeft,
                child: StatusBadge(status: shipment.status),
              ),
            ),
            Expanded(flex: 2, child: Text(shipment.expectedDate, style: textTheme.bodyMedium)),
          ],
        ),
      ),
    );
  }
}

/// Картка посилки для вигляду «сітка» (SliverGrid).
class _ShipmentCard extends StatelessWidget {
  const _ShipmentCard({required this.shipment});

  final Shipment shipment;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radius),
        side: const BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppSpacing.radius),
        onTap: () => ShipmentDetailsScreen.open(context, shipment),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.medium),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    shipment.isIncoming ? Icons.call_received : Icons.call_made,
                    size: 18,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 6),
                  Text(shipment.direction, style: textTheme.bodySmall),
                  const Spacer(),
                  StatusBadge(status: shipment.status),
                ],
              ),
              const SizedBox(height: AppSpacing.normal),
              Text(
                shipment.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
              ),
              const Spacer(),
              Text('${shipment.carrier} · ТТН ${shipment.trackingNumber}', style: textTheme.bodySmall),
              const SizedBox(height: 4),
              Text('Очікується: ${shipment.expectedDate}', style: textTheme.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}
