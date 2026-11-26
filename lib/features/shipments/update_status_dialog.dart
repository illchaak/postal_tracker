import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/date_format.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_dropdown.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/message_banner.dart';
import '../../models/shipment.dart';
import '../../models/shipment_status.dart';
import '../../models/status_event.dart';
import '../../state/shipments_provider.dart';

/// Модальна панель оновлення статусу доставки (FR11).
/// Новий запис додається на початок історії статусів через ShipmentsProvider.
/// Повертає true, якщо статус збережено.
class UpdateStatusDialog extends StatefulWidget {
  const UpdateStatusDialog({super.key, required this.shipment});

  final Shipment shipment;

  @override
  State<UpdateStatusDialog> createState() => _UpdateStatusDialogState();
}

class _UpdateStatusDialogState extends State<UpdateStatusDialog> {
  final _formKey = GlobalKey<FormState>();
  final _locationController = TextEditingController();
  final _commentController = TextEditingController();
  late final TextEditingController _dateController;
  late final TextEditingController _timeController;
  late ShipmentStatus _status;

  @override
  void initState() {
    super.initState();
    context.read<ShipmentsProvider>().clearSaveError();
    final now = DateTime.now();
    _status = widget.shipment.status;
    _dateController = TextEditingController(text: DateFormatter.date(now));
    _timeController = TextEditingController(text: DateFormatter.time(now));
  }

  @override
  void dispose() {
    _locationController.dispose();
    _commentController.dispose();
    _dateController.dispose();
    _timeController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      firstDate: DateTime(2024),
      lastDate: DateTime(2030),
      initialDate: Shipment.parseDate(_dateController.text) ?? DateTime.now(),
    );
    if (date != null) _dateController.text = DateFormatter.date(date);
  }

  Future<void> _pickTime() async {
    final time = await showTimePicker(context: context, initialTime: TimeOfDay.now());
    if (time != null) {
      _timeController.text =
          '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final comment = _commentController.text.trim();
    final event = StatusEvent(
      status: _status,
      dateTime: '${_dateController.text}, ${_timeController.text}',
      location: _locationController.text.trim(),
      comment: comment.isEmpty ? null : comment,
    );

    final success = await context.read<ShipmentsProvider>().updateStatus(widget.shipment, event);
    if (success && mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final provider = context.watch<ShipmentsProvider>();

    return Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Оновити статус', style: textTheme.titleLarge),
                const SizedBox(height: 4),
                Text(
                  '${widget.shipment.title} · ТТН ${widget.shipment.trackingNumber}',
                  style: textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 22),
                if (provider.saveError != null) ...[
                  MessageBanner(message: provider.saveError!),
                  const SizedBox(height: 14),
                ],
                AppDropdown<ShipmentStatus>(
                  label: 'Новий статус *',
                  value: _status,
                  items: ShipmentStatus.values,
                  itemLabel: (status) => status.label,
                  onChanged: (status) {
                    if (status != null) setState(() => _status = status);
                  },
                ),
                const SizedBox(height: 14),
                AppTextField(
                  label: 'Місцезнаходження *',
                  hint: 'Наприклад, Львів, відділення №12',
                  controller: _locationController,
                  enabled: !provider.isSaving,
                  validator: (value) => Validators.requiredField(value, message: 'Вкажіть, де зараз посилка'),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: AppTextField(
                        label: 'Дата',
                        controller: _dateController,
                        readOnly: true,
                        suffixIcon: Icons.calendar_today_outlined,
                        onTap: _pickDate,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: AppTextField(
                        label: 'Час',
                        controller: _timeController,
                        readOnly: true,
                        suffixIcon: Icons.schedule,
                        onTap: _pickTime,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                AppTextField(
                  label: 'Коментар',
                  hint: 'Необов’язково',
                  controller: _commentController,
                  enabled: !provider.isSaving,
                  maxLines: 3,
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    AppButton(
                      label: 'Скасувати',
                      variant: AppButtonVariant.secondary,
                      onPressed: provider.isSaving ? null : () => Navigator.pop(context, false),
                    ),
                    const SizedBox(width: 12),
                    AppButton(label: 'Зберегти', isLoading: provider.isSaving, onPressed: _save),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
