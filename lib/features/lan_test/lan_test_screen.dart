import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/colors.dart';
import '../../app/providers.dart';
import '../../core/constants.dart';
import '../../data/models.dart';
import 'lan_session.dart';

/// Тестовый экран сети (этап 1): проверка обмена сообщениями между телефонами по Wi-Fi.
class LanTestScreen extends ConsumerStatefulWidget {
  const LanTestScreen({super.key});

  @override
  ConsumerState<LanTestScreen> createState() => _LanTestScreenState();
}

class _LanTestScreenState extends ConsumerState<LanTestScreen> {
  final _address = TextEditingController();
  final _input = TextEditingController();

  @override
  void dispose() {
    _address.dispose();
    _input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(lanSessionProvider);
    final ctrl = ref.read(lanSessionProvider.notifier);
    final myId = ref.watch(currentProfileProvider).valueOrNull?.id;
    final messages = session.messages;

    return Scaffold(
      appBar: AppBar(title: const Text(kAppName), centerTitle: false),
      body: SafeArea(
        child: Column(
          children: [
            _statusBar(session),
            ExpansionTile(
              title: const Text('Сеть: сервер и подключение'),
              initiallyExpanded:
                  !session.serverRunning && session.link == LinkState.offline,
              childrenPadding: const EdgeInsets.only(bottom: 8),
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 280),
                  child: SingleChildScrollView(
                    child: Column(
                      children: [
                        _serverCard(session, ctrl),
                        _clientCard(session, ctrl),
                        _logView(session),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            if (session.error != null) _errorBanner(session.error!),
            Expanded(
              child: messages.isEmpty
                  ? const Center(
                      child: Text(
                        'Сообщений пока нет',
                        style: TextStyle(color: LanixColors.textSecondary),
                      ),
                    )
                  : ListView.builder(
                      reverse: true,
                      padding: const EdgeInsets.all(12),
                      itemCount: messages.length,
                      itemBuilder: (_, i) =>
                          _bubble(messages[messages.length - 1 - i], myId),
                    ),
            ),
            _inputBar(ctrl),
          ],
        ),
      ),
    );
  }

  Widget _statusBar(LanSessionState s) {
    final (color, text) = switch (s.link) {
      LinkState.online => (LanixColors.online, 'Подключено к ${s.linkedTo}'),
      LinkState.connecting => (LanixColors.accentBlue, 'Подключаемся…'),
      LinkState.lost => (LanixColors.error, 'Организатор недоступен'),
      LinkState.offline => (
          LanixColors.offline,
          s.serverRunning ? 'Сервер работает, вы не подключены' : 'Нет подключения',
        ),
    };
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(color: LanixColors.textSecondary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _serverCard(LanSessionState s, LanSessionController ctrl) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Я организатор',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: LanixColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Сначала включи точку доступа в настройках Android, потом запусти сервер.',
            style: TextStyle(color: LanixColors.textSecondary, fontSize: 12),
          ),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: s.serverRunning ? ctrl.stopServer : ctrl.startServer,
            icon: Icon(
              s.serverRunning ? Icons.stop_circle_outlined : Icons.wifi_tethering,
            ),
            label: Text(s.serverRunning ? 'Остановить сервер' : 'Запустить сервер'),
          ),
          for (final address in s.serverAddresses)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: SelectableText(
                address,
                style: const TextStyle(color: LanixColors.textPrimary),
              ),
            ),
        ],
      ),
    );
  }

  Widget _clientCard(LanSessionState s, LanSessionController ctrl) {
    final online = s.link == LinkState.online;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Я участник',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: LanixColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _address,
            keyboardType: TextInputType.url,
            decoration: InputDecoration(
              labelText: 'Адрес организатора',
              hintText: '192.168.43.1:$kLanPort',
            ),
          ),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: s.link == LinkState.connecting
                ? null
                : (online ? ctrl.disconnect : () => ctrl.connect(_address.text)),
            child: Text(online ? 'Отключиться' : 'Подключиться'),
          ),
        ],
      ),
    );
  }

  Widget _logView(LanSessionState s) {
    final lines = s.log.reversed.take(6).toList();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final line in lines)
            Text(
              line,
              style: const TextStyle(
                color: LanixColors.textSecondary,
                fontSize: 12,
              ),
            ),
        ],
      ),
    );
  }

  Widget _errorBanner(String text) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: LanixColors.error.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(text, style: const TextStyle(color: LanixColors.error)),
    );
  }

  Widget _bubble(ChatMessage m, String? myId) {
    final mine = m.fromId == myId;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
        constraints: const BoxConstraints(maxWidth: 300),
        decoration: BoxDecoration(
          color: mine ? LanixColors.accent : LanixColors.card,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!mine)
              Text(
                m.fromName,
                style: const TextStyle(
                  color: LanixColors.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            Text(
              m.text,
              style: const TextStyle(color: LanixColors.textPrimary, fontSize: 16),
            ),
            const SizedBox(height: 2),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _time(m.createdAt),
                  style: const TextStyle(
                    color: LanixColors.textSecondary,
                    fontSize: 11,
                  ),
                ),
                if (mine) ...[
                  const SizedBox(width: 4),
                  Icon(
                    _statusIcon(m.status),
                    size: 14,
                    color: m.status == MessageStatus.failed
                        ? LanixColors.error
                        : LanixColors.textSecondary,
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  IconData _statusIcon(MessageStatus status) => switch (status) {
        MessageStatus.sending => Icons.schedule,
        MessageStatus.sent => Icons.done,
        MessageStatus.failed => Icons.error_outline,
      };

  String _time(int ms) {
    final t = DateTime.fromMillisecondsSinceEpoch(ms);
    return '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
  }

  Widget _inputBar(LanSessionController ctrl) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _input,
              minLines: 1,
              maxLines: 4,
              decoration:
                  const InputDecoration(hintText: 'Написать сообщение...'),
            ),
          ),
          const SizedBox(width: 8),
          IconButton.filled(
            onPressed: () {
              final text = _input.text;
              _input.clear();
              ctrl.sendText(text);
            },
            icon: const Icon(Icons.send),
          ),
        ],
      ),
    );
  }
}
