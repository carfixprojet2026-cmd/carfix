import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

/// Shared operational status toggle card used by both Garages and Parts Dealers.
class PartnerStatusCard extends StatelessWidget {
  final bool isOnline;
  final bool isLoading;
  final String onlineTitle;
  final String offlineTitle;
  final String onlineSubtitle;
  final String offlineSubtitle;
  final ValueChanged<bool> onToggle;

  const PartnerStatusCard({
    super.key,
    required this.isOnline,
    this.isLoading = false,
    required this.onlineTitle,
    required this.offlineTitle,
    required this.onlineSubtitle,
    required this.offlineSubtitle,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: isLoading ? null : () => onToggle(!isOnline),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surfaceContainerLow,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isOnline
                ? AppColors.primaryOrange.withValues(alpha: 0.45)
                : AppColors.borderSlate.withValues(alpha: 0.7),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: isOnline
                    ? AppColors.primaryOrange.withValues(alpha: 0.14)
                    : AppColors.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                isOnline ? Icons.sensors_rounded : Icons.pause_circle_outline,
                color: isOnline ? AppColors.primaryOrange : AppColors.textMuted,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isOnline ? onlineTitle : offlineTitle,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    isOnline ? onlineSubtitle : offlineSubtitle,
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ),
            ),
            if (isLoading)
              const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.primaryOrange,
                ),
              )
            else
              Switch(
                value: isOnline,
                onChanged: onToggle,
                activeThumbColor: Colors.white,
                activeTrackColor: AppColors.primaryOrange,
                inactiveThumbColor: AppColors.textMuted,
                inactiveTrackColor: AppColors.surfaceContainerHigh,
              ),
          ],
        ),
      ),
    );
  }
}

/// Shared card shell for partner settings sections.
class PartnerSectionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String badge;
  final List<Widget> children;

  const PartnerSectionCard({
    super.key,
    required this.icon,
    required this.title,
    required this.badge,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.borderSlate.withValues(alpha: 0.7),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(icon, color: AppColors.primaryOrange, size: 18),
                  const SizedBox(width: 8),
                  Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              Text(
                badge,
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ...children,
        ],
      ),
    );
  }
}

/// Shared labeled input field for partner settings.
class PartnerLabeledField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final IconData icon;
  final String? hintText;
  final int maxLines;
  final TextInputType keyboardType;

  const PartnerLabeledField({
    super.key,
    required this.label,
    required this.controller,
    required this.icon,
    this.hintText,
    this.maxLines = 1,
    this.keyboardType = TextInputType.text,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppColors.textMuted,
            fontSize: 10,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.8,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          maxLines: maxLines,
          keyboardType: keyboardType,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 13.5,
            fontWeight: FontWeight.w500,
          ),
          decoration: InputDecoration(
            hintText: hintText,
            hintStyle: TextStyle(
              color: Colors.white.withValues(alpha: 0.3),
              fontSize: 12.5,
            ),
            prefixIcon: Icon(icon, color: AppColors.textMuted, size: 17),
            filled: true,
            fillColor: AppColors.surfaceCharcoal,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 12,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(11),
              borderSide: BorderSide(
                color: AppColors.borderSlate.withValues(alpha: 0.55),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(11),
              borderSide: const BorderSide(color: AppColors.primaryOrange),
            ),
          ),
        ),
      ],
    );
  }
}

/// Shared capacity stepper row (e.g. Service Bays or Hold Shelf Bays).
class PartnerStepperRow extends StatelessWidget {
  final String headerLabel;
  final String valueLabel;
  final IconData icon;
  final int count;
  final int min;
  final int max;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;

  const PartnerStepperRow({
    super.key,
    required this.headerLabel,
    required this.valueLabel,
    required this.icon,
    required this.count,
    this.min = 1,
    this.max = 32,
    required this.onDecrement,
    required this.onIncrement,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          headerLabel,
          style: const TextStyle(
            color: AppColors.textMuted,
            fontSize: 10,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.8,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.surfaceCharcoal,
            borderRadius: BorderRadius.circular(11),
            border: Border.all(
              color: AppColors.borderSlate.withValues(alpha: 0.55),
            ),
          ),
          child: Row(
            children: [
              Icon(icon, color: AppColors.primaryOrange, size: 18),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  valueLabel,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              _stepBtn(Icons.remove, count > min ? onDecrement : null),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  '$count',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              _stepBtn(Icons.add, count < max ? onIncrement : null),
            ],
          ),
        ),
      ],
    );
  }

  Widget _stepBtn(IconData icon, VoidCallback? onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(7),
      child: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          color: AppColors.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(7),
        ),
        child: Icon(
          icon,
          color: onTap != null ? Colors.white : AppColors.textMuted,
          size: 16,
        ),
      ),
    );
  }
}

/// Reusable Days (From -> To) & Hours (From -> To) picker for all partner roles.
class PartnerOperatingHoursPicker extends StatefulWidget {
  final String label;
  final String initialValue;
  final ValueChanged<String> onChanged;

  const PartnerOperatingHoursPicker({
    super.key,
    this.label = 'SERVICE OPERATING HOURS',
    required this.initialValue,
    required this.onChanged,
  });

  @override
  State<PartnerOperatingHoursPicker> createState() =>
      _PartnerOperatingHoursPickerState();
}

class _PartnerOperatingHoursPickerState
    extends State<PartnerOperatingHoursPicker> {
  static const List<String> _days = [
    'Sat',
    'Sun',
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
  ];

  late String _fromDay;
  late String _toDay;
  late TimeOfDay _fromTime;
  late TimeOfDay _toTime;

  @override
  void initState() {
    super.initState();
    _parseInitial(widget.initialValue);
  }

  @override
  void didUpdateWidget(covariant PartnerOperatingHoursPicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialValue != widget.initialValue &&
        widget.initialValue.trim().isNotEmpty) {
      _parseInitial(widget.initialValue);
    }
  }

  void _parseInitial(String raw) {
    _fromDay = 'Sat';
    _toDay = 'Thu';
    _fromTime = const TimeOfDay(hour: 8, minute: 0);
    _toTime = const TimeOfDay(hour: 18, minute: 0);

    final dayMatch = RegExp(
      r'\b(Sat|Sun|Mon|Tue|Wed|Thu|Fri)\s*-\s*(Sat|Sun|Mon|Tue|Wed|Thu|Fri)\b',
      caseSensitive: false,
    ).firstMatch(raw);
    if (dayMatch != null) {
      _fromDay = _capitalizeDay(dayMatch.group(1)!);
      _toDay = _capitalizeDay(dayMatch.group(2)!);
    }

    final timeMatches = RegExp(
      r'(\d{1,2}):(\d{2})\s*(AM|PM)',
      caseSensitive: false,
    ).allMatches(raw).toList();
    if (timeMatches.isNotEmpty) {
      _fromTime = _toTimeOfDay(timeMatches[0]);
    }
    if (timeMatches.length >= 2) {
      _toTime = _toTimeOfDay(timeMatches[1]);
    }
  }

  String _capitalizeDay(String d) {
    final lower = d.toLowerCase();
    return _days.firstWhere(
      (day) => day.toLowerCase() == lower,
      orElse: () => 'Sat',
    );
  }

  TimeOfDay _toTimeOfDay(RegExpMatch m) {
    var h = int.tryParse(m.group(1) ?? '8') ?? 8;
    final min = int.tryParse(m.group(2) ?? '0') ?? 0;
    final ampm = (m.group(3) ?? 'AM').toUpperCase();
    if (ampm == 'PM' && h != 12) h += 12;
    if (ampm == 'AM' && h == 12) h = 0;
    return TimeOfDay(hour: h.clamp(0, 23), minute: min.clamp(0, 59));
  }

  String _formatTime(TimeOfDay t) {
    final isPm = t.hour >= 12;
    var h12 = t.hour % 12;
    if (h12 == 0) h12 = 12;
    final mStr = t.minute.toString().padLeft(2, '0');
    return '$h12:$mStr ${isPm ? 'PM' : 'AM'}';
  }

  void _emit() {
    widget.onChanged(
      '$_fromDay - $_toDay: ${_formatTime(_fromTime)} - ${_formatTime(_toTime)}',
    );
  }

  Future<void> _pickTime({required bool isStart}) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: isStart ? _fromTime : _toTime,
    );
    if (picked == null) return;
    setState(() {
      if (isStart) {
        _fromTime = picked;
      } else {
        _toTime = picked;
      }
    });
    _emit();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.label,
          style: const TextStyle(
            color: AppColors.textMuted,
            fontSize: 10,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.8,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.surfaceCharcoal,
            borderRadius: BorderRadius.circular(11),
            border: Border.all(
              color: AppColors.borderSlate.withValues(alpha: 0.55),
            ),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  const Icon(Icons.date_range_outlined,
                      color: AppColors.primaryOrange, size: 17),
                  const SizedBox(width: 8),
                  const Text(
                    'Days:',
                    style: TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _dayDropdown(
                      value: _fromDay,
                      onChanged: (v) {
                        if (v == null) return;
                        setState(() => _fromDay = v);
                        _emit();
                      },
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8),
                    child: Text(
                      'to',
                      style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                    ),
                  ),
                  Expanded(
                    child: _dayDropdown(
                      value: _toDay,
                      onChanged: (v) {
                        if (v == null) return;
                        setState(() => _toDay = v);
                        _emit();
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(Icons.access_time_rounded,
                      color: AppColors.primaryOrange, size: 17),
                  const SizedBox(width: 8),
                  const Text(
                    'Hours:',
                    style: TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: _timeButton(
                      label: _formatTime(_fromTime),
                      onTap: () => _pickTime(isStart: true),
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8),
                    child: Text(
                      'to',
                      style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                    ),
                  ),
                  Expanded(
                    child: _timeButton(
                      label: _formatTime(_toTime),
                      onTap: () => _pickTime(isStart: false),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _dayDropdown({
    required String value,
    required ValueChanged<String?> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.borderSlate.withValues(alpha: 0.5)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          dropdownColor: AppColors.surfaceContainerHigh,
          iconEnabledColor: AppColors.primaryOrange,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
          items: _days
              .map((d) => DropdownMenuItem(value: d, child: Text(d)))
              .toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }

  Widget _timeButton({
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.surfaceContainerLow,
          borderRadius: BorderRadius.circular(8),
          border:
              Border.all(color: AppColors.borderSlate.withValues(alpha: 0.5)),
        ),
        child: Center(
          child: Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}
