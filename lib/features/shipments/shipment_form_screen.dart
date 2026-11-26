import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/app_routes.dart';
import '../../core/data/mock_data.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/app_dropdown.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/utils/date_format.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/breadcrumbs.dart';
import '../../core/widgets/message_banner.dart';
import '../../core/widgets/photo_upload_button.dart';
import '../../models/shipment.dart';
import '../../models/shipment_status.dart';
import '../../models/status_event.dart';
import '../../models/uploaded_file.dart';
import '../../state/auth_provider.dart';
import '../../state/shipments_provider.dart';

/// Форма створення (FR8) або редагування (FR9) відправлення.
/// Якщо [shipment] переданий — форма заповнена його даними.
/// Збереження виконується через ShipmentsProvider.
class ShipmentFormScreen extends StatefulWidget {
  const ShipmentFormScreen({super.key, this.shipment});

  final Shipment? shipment;

  bool get isEditing => shipment != null;

  static void open(BuildContext context, {Shipment? shipment}) {
    Navigator.of(context).push(AppRoutes.page(ShipmentFormScreen(shipment: shipment)));
  }

  @override
  State<ShipmentFormScreen> createState() => _ShipmentFormScreenState();
}

class _ShipmentFormScreenState extends State<ShipmentFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late String _carrier;
  late bool _isIncoming;
  late ShipmentStatus _status;
  late final TextEditingController _titleController;
  late final TextEditingController _trackingController;
  late final TextEditingController _senderController;
  late final TextEditingController _recipientController;
  late final TextEditingController _destinationController;
  late final TextEditingController _costController;
  late final TextEditingController _noteController;
  late final TextEditingController _sentDateController;
  late final TextEditingController _expectedDateController;

  /// Фото посилки у хмарному сховищі (посилання і шлях до файлу).
  String? _photoUrl;
  String? _photoPath;

  /// Порожнє значення замість заглушки «—».
  static String _text(String? value) => (value == null || value == '—') ? '' : value;

  /// «—» для порожніх необов'язкових полів.
  static String _orDash(TextEditingController controller) {
    final text = controller.text.trim();
    return text.isEmpty ? '—' : text;
  }

  @override
  void initState() {
    super.initState();
    context.read<ShipmentsProvider>().clearSaveError();
    final shipment = widget.shipment;
    _titleController = TextEditingController(text: shipment?.title);
    _trackingController = TextEditingController(text: shipment?.trackingNumber);
    _senderController = TextEditingController(text: _text(shipment?.sender));
    _recipientController = TextEditingController(
      text: shipment != null ? _text(shipment.recipient) : context.read<AuthProvider>().user?.fullName,
    );
    _destinationController = TextEditingController(text: _text(shipment?.destination));
    _costController = TextEditingController(text: _text(shipment?.cost).replaceAll(' грн', ''));
    _noteController = TextEditingController(text: shipment?.note);
    _carrier = shipment?.carrier ?? MockData.carriers.first;
    _isIncoming = shipment?.isIncoming ?? true;
    _status = shipment?.status ?? ShipmentStatus.created;
    _sentDateController = TextEditingController(text: _text(shipment?.sentDate));
    _expectedDateController = TextEditingController(text: _text(shipment?.expectedDate));
    _photoUrl = shipment?.photoUrl;
    _photoPath = shipment?.photoPath;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _trackingController.dispose();
    _senderController.dispose();
    _recipientController.dispose();
    _destinationController.dispose();
    _costController.dispose();
    _noteController.dispose();
    _sentDateController.dispose();
    _expectedDateController.dispose();
    super.dispose();
  }

  /// Системний вибір дати.
  Future<void> _pickDate(TextEditingController controller) async {
    final date = await showDatePicker(
      context: context,
      firstDate: DateTime(2024),
      lastDate: DateTime(2030),
      initialDate: Shipment.parseDate(controller.text) ?? DateTime.now(),
    );
    if (date != null) controller.text = DateFormatter.date(date);
  }

  Future<void> _save() async {
    final provider = context.read<ShipmentsProvider>();
    if (provider.isSaving) return;
    // Локальна валідація полів.
    if (!_formKey.currentState!.validate()) return;

    final cost = _costController.text.trim();
    final note = _noteController.text.trim();
    final old = widget.shipment;

    final shipment = Shipment(
      id: old?.id ?? '', // id нової посилки згенерує Firestore
      title: _titleController.text.trim(),
      trackingNumber: _trackingController.text.trim(),
      carrier: _carrier,
      isIncoming: _isIncoming,
      status: _status,
      expectedDate: _orDash(_expectedDateController),
      sender: _orDash(_senderController),
      recipient: _orDash(_recipientController),
      destination: _orDash(_destinationController),
      sentDate: _orDash(_sentDateController),
      cost: cost.isEmpty ? '—' : '$cost грн',
      note: note.isEmpty ? null : note,
      photoUrl: _photoUrl,
      photoPath: _photoPath,
      history: _buildHistory(old),
    );

    final success = widget.isEditing ? await provider.update(shipment) : await provider.add(shipment);
    if (!success || !mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(widget.isEditing ? 'Зміни збережено' : 'Посилку «${shipment.title}» додано'),
        behavior: SnackBarBehavior.floating,
        width: 460,
      ),
    );
    Navigator.of(context).pop();
  }

  /// Нова посилка отримує перший запис в історії; якщо під час редагування
  /// змінено статус — у історію додається новий запис.
  List<StatusEvent> _buildHistory(Shipment? old) {
    StatusEvent event(String location) => StatusEvent(
          status: _status,
          dateTime: DateFormatter.dateTime(DateTime.now()),
          location: location,
        );
    if (old == null) return [event('Посилку додано до трекера')];
    if (old.status != _status) return [event('Статус змінено вручну'), ...old.history];
    return old.history;
  }

  /// Номер ТТН: формат + перевірка, що такої посилки ще немає.
  String? _validateTrackingNumber(String? value) {
    final error = Validators.trackingNumber(value);
    if (error != null) return error;
    final taken = context.read<ShipmentsProvider>().isTrackingNumberTaken(
          value!,
          exceptId: widget.shipment?.id,
        );
    return taken ? 'Посилка з таким номером ТТН уже є у списку' : null;
  }

  /// Дата у форматі дд.мм.рррр (поле необов'язкове).
  String? _validateDate(String? value) {
    if (value == null || value.isEmpty) return null;
    return Shipment.parseDate(value) == null ? 'Формат дати: дд.мм.рррр' : null;
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.isEditing ? 'Редагування посилки' : 'Нова посилка';
    // Стан збереження з провайдера: індикатор на кнопці та помилка.
    final isSaving = context.select<ShipmentsProvider, bool>((p) => p.isSaving);
    final saveError = context.select<ShipmentsProvider, String?>((p) => p.saveError);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.xLarge),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Breadcrumbs(parent: 'Посилки', current: title),
          const SizedBox(height: AppSpacing.small),
          Text(title, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: AppSpacing.large),
          AppCard(
            child: Form(
              key: _formKey,
              child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (saveError != null) ...[
                  MessageBanner(message: saveError),
                  const SizedBox(height: 18),
                ],
                _twoColumns(
                  AppTextField(
                    label: 'Назва відправлення *',
                    controller: _titleController,
                    hint: 'Наприклад, «Книги для навчання»',
                    validator: (value) => Validators.requiredField(value, message: 'Введіть назву відправлення'),
                  ),
                  AppTextField(
                    label: 'Номер ТТН *',
                    controller: _trackingController,
                    hint: '14 цифр для Нової пошти',
                    validator: _validateTrackingNumber,
                  ),
                ),
                _twoColumns(
                  AppDropdown<String>(
                    label: 'Перевізник *',
                    value: _carrier,
                    items: MockData.carriers,
                    itemLabel: (carrier) => carrier,
                    onChanged: (value) => setState(() => _carrier = value ?? _carrier),
                  ),
                  _DirectionSelector(
                    isIncoming: _isIncoming,
                    onChanged: (value) => setState(() => _isIncoming = value),
                  ),
                ),
                _twoColumns(
                  AppTextField(
                    label: 'Відправник',
                    controller: _senderController,
                    hint: "Ім'я або назва компанії",
                  ),
                  AppTextField(
                    label: 'Отримувач',
                    controller: _recipientController,
                  ),
                ),
                _twoColumns(
                  AppTextField(
                    label: 'Пункт отримання',
                    controller: _destinationController,
                    hint: 'Місто, відділення або поштомат',
                  ),
                  AppDropdown<ShipmentStatus>(
                    label: 'Статус',
                    value: _status,
                    items: ShipmentStatus.values,
                    itemLabel: (status) => status.label,
                    onChanged: (value) => setState(() => _status = value ?? _status),
                  ),
                ),
                _twoColumns(
                  Row(
                    children: [
                      Expanded(
                        child: AppTextField(
                          label: 'Дата відправлення',
                          controller: _sentDateController,
                          hint: 'дд.мм.рррр',
                          readOnly: true,
                          suffixIcon: Icons.calendar_today_outlined,
                          validator: _validateDate,
                          onTap: () => _pickDate(_sentDateController),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.medium),
                      Expanded(
                        child: AppTextField(
                          label: 'Очікувана дата',
                          controller: _expectedDateController,
                          hint: 'дд.мм.рррр',
                          readOnly: true,
                          suffixIcon: Icons.calendar_today_outlined,
                          validator: _validateDate,
                          onTap: () => _pickDate(_expectedDateController),
                        ),
                      ),
                    ],
                  ),
                  AppTextField(
                    label: 'Вартість доставки, грн',
                    controller: _costController,
                    hint: '0',
                    keyboardType: TextInputType.number,
                    validator: (value) {
                      final text = value?.trim() ?? '';
                      if (text.isEmpty) return null;
                      return double.tryParse(text.replaceAll(',', '.')) == null ? 'Введіть число' : null;
                    },
                  ),
                ),
                _twoColumns(
                  AppTextField(
                    label: 'Примітка',
                    controller: _noteController,
                    hint: 'Додаткова інформація…',
                    maxLines: 4,
                  ),
                  _PhotoField(
                    photoUrl: _photoUrl,
                    onUploaded: (file) => setState(() {
                      _photoUrl = file.url;
                      _photoPath = file.path;
                    }),
                    onRemove: () => setState(() {
                      _photoUrl = null;
                      _photoPath = null;
                    }),
                  ),
                ),
                Text('* — обов’язкові поля', style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: AppSpacing.large),
                const Divider(height: 1),
                const SizedBox(height: AppSpacing.medium),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    AppButton(
                      label: 'Скасувати',
                      variant: AppButtonVariant.secondary,
                      onPressed: isSaving ? null : () => Navigator.of(context).pop(),
                    ),
                    const SizedBox(width: 12),
                    AppButton(
                      label: widget.isEditing ? 'Зберегти зміни' : 'Зберегти',
                      isLoading: isSaving,
                      onPressed: _save,
                    ),
                  ],
                ),
              ],
            ),
            ),
          ),
        ],
      ),
    );
  }

  /// Два поля в рядок у широкому вікні, одне під одним — у вузькому.
  Widget _twoColumns(Widget left, Widget right) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < 640) {
            return Column(children: [left, const SizedBox(height: 18), right]);
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: left),
              const SizedBox(width: AppSpacing.large),
              Expanded(child: right),
            ],
          );
        },
      ),
    );
  }
}

/// Перемикач «Вхідна / Вихідна» (segmented control).
class _DirectionSelector extends StatelessWidget {
  const _DirectionSelector({required this.isIncoming, required this.onChanged});

  final bool isIncoming;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Напрямок', style: Theme.of(context).textTheme.labelMedium),
        const SizedBox(height: 6),
        SegmentedButton<bool>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: true, label: Text('Вхідна')),
            ButtonSegment(value: false, label: Text('Вихідна')),
          ],
          selected: {isIncoming},
          onSelectionChanged: (selection) => onChanged(selection.first),
        ),
      ],
    );
  }
}

/// Фото посилки або чека (FR14): завантаження у хмарне сховище
/// через PhotoUploadProvider і попередній перегляд.
class _PhotoField extends StatelessWidget {
  const _PhotoField({required this.photoUrl, required this.onUploaded, required this.onRemove});

  final String? photoUrl;
  final ValueChanged<UploadedFile> onUploaded;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Фото посилки або чека', style: Theme.of(context).textTheme.labelMedium),
        const SizedBox(height: 6),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                color: const Color(0xFFFAFAFC),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFB9C9E6)),
              ),
              clipBehavior: Clip.antiAlias,
              child: photoUrl == null
                  ? const Icon(Icons.image_outlined, color: AppColors.primary)
                  : Image.network(
                      photoUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const Icon(Icons.broken_image_outlined),
                    ),
            ),
            const SizedBox(width: AppSpacing.medium),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  PhotoUploadScope(
                    folder: 'shipments',
                    child: PhotoUploadButton(
                      label: photoUrl == null ? 'Завантажити фото' : 'Замінити фото',
                      onUploaded: onUploaded,
                    ),
                  ),
                  if (photoUrl != null)
                    TextButton.icon(
                      onPressed: onRemove,
                      style: TextButton.styleFrom(foregroundColor: AppColors.danger),
                      icon: const Icon(Icons.delete_outline, size: 16),
                      label: const Text('Прибрати фото'),
                    ),
                  const SizedBox(height: 4),
                  Text('JPG, PNG до 5 МБ', style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}
