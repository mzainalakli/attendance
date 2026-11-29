import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../models/monitor_item.dart';
import '../models/student_info.dart';

class BadgeInfo {
  const BadgeInfo(this.text, this.color, this.icon);
  final String text;
  final Color color;
  final IconData icon;
}

BadgeInfo badgeFor(MonitorItem item) {
  if (item.lastError != null && item.lastStatus == null) {
    final needLogin = item.lastError!.toLowerCase().contains('login');
    return BadgeInfo(needLogin ? 'Perlu Login' : 'Error', Colors.grey.shade600,
        needLogin ? Icons.login : Icons.error_outline);
  }
  if (item.lastError != null) {
    final needLogin = item.lastError!.toLowerCase().contains('login');
    return BadgeInfo(needLogin ? 'Perlu Login' : 'Error', Colors.grey.shade600,
        needLogin ? Icons.login : Icons.error_outline);
  }
  switch (item.lastStatus.state) {
    case AttendanceState.checkedIn:
      return const BadgeInfo('Sudah Absen', Color(0xFF2E7D32), Icons.check_circle);
    case AttendanceState.notCheckedIn:
      return const BadgeInfo('Belum Absen', Color(0xFFE65100), Icons.warning_amber);
    case AttendanceState.outsideWindow:
      return BadgeInfo(
          'Di Luar Jam Absen', Colors.grey.shade600, Icons.schedule);
    case AttendanceState.error:
      final code = item.lastStatus?.code;
      return BadgeInfo(code == null || code.isEmpty ? 'Error' : 'Error: $code',
          Colors.grey.shade600, Icons.error_outline);
    case AttendanceState.unknown:
      return BadgeInfo('Belum dicek', Colors.grey.shade600, Icons.help_outline);
  }
}

class StatusCard extends StatelessWidget {
  const StatusCard({
    super.key,
    required this.item,
    required this.isChecking,
    required this.onTap,
    required this.onEdit,
    required this.onToggle,
  });

  final MonitorItem item;
  final bool isChecking;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final ValueChanged<bool> onToggle;

  @override
  Widget build(BuildContext context) {
    final s = item.lastStatus;
    final badge = badgeFor(item);
    final theme = Theme.of(context);
    final fmt = DateFormat('d MMM HH:mm:ss');
    final disabled = !item.isEnabled;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Opacity(
          opacity: disabled ? 0.55 : 1,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 4, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(item.label,
                          style: theme.textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.bold),
                          overflow: TextOverflow.ellipsis),
                    ),
                    IconButton(
                      tooltip: 'Edit',
                      icon: const Icon(Icons.edit_outlined),
                      onPressed: onEdit,
                    ),
                    Switch(value: item.isEnabled, onChanged: onToggle),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s?.name?.isNotEmpty == true ? s!.name! : '—',
                          style: theme.textTheme.bodyLarge),
                      const SizedBox(height: 2),
                      Text('Kamar-Bed: ${s?.roomBed ?? '-'}',
                          style: theme.textTheme.bodyMedium),
                      if (s?.serverTime != null)
                        Text('Waktu server: ${s!.serverTime}',
                            style: theme.textTheme.bodySmall),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          if (isChecking)
                            const SizedBox(
                                width: 20,
                                height: 20,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2))
                          else
                            Chip(
                              avatar: Icon(badge.icon,
                                  size: 18, color: Colors.white),
                              label: Text(badge.text,
                                  style: const TextStyle(color: Colors.white)),
                              backgroundColor: badge.color,
                              visualDensity: VisualDensity.compact,
                              side: BorderSide.none,
                            ),
                          const SizedBox(width: 8),
                          if (s?.returnPending == true)
                            const Text('Return pending',
                                style: TextStyle(fontSize: 12)),
                          if (s?.earlyAvailable == true)
                            const Padding(
                              padding: EdgeInsets.only(left: 6),
                              child: Text('Early tersedia',
                                  style: TextStyle(fontSize: 12)),
                            ),
                        ],
                      ),
                      if (item.lastError != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(item.lastError!,
                              style: theme.textTheme.bodySmall
                                  ?.copyWith(color: theme.colorScheme.error)),
                        ),
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          item.lastCheckedAt == null
                              ? 'Belum pernah dicek'
                              : 'Dicek: ${fmt.format(item.lastCheckedAt!)}',
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
