import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/chat_message.dart';
import '../viewmodels/chat_view_model.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> with WidgetsBindingObserver {
  final _targetUserController = TextEditingController();
  final _messageController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ChatViewModel>().init();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    context.read<ChatViewModel>().onLifecycleChanged(state);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _targetUserController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ChatViewModel>();

    return Scaffold(
      appBar: AppBar(
        title: Text('Chat - ${vm.session.username} (${vm.session.userId})'),
        actions: [
          IconButton(
            onPressed: vm.logout,
            icon: const Icon(Icons.logout),
            tooltip: 'Cerrar sesión',
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _targetUserController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'User ID destino',
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: TextField(
                    controller: _messageController,
                    decoration: const InputDecoration(labelText: 'Mensaje'),
                  ),
                ),
                const SizedBox(width: 12),
                FilledButton(
                  onPressed: vm.isSending ? null : () => _send(context),
                  child: const Text('Enviar'),
                ),
              ],
            ),
          ),
          if (vm.error != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text(
                vm.error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          const Divider(height: 1),
          Expanded(
            child: vm.messages.isEmpty
                ? const Center(
                    child: Text('Sin mensajes todavía.'),
                  )
                : ListView.builder(
                    reverse: true,
                    itemCount: vm.messages.length,
                    itemBuilder: (context, index) {
                      final item = vm.messages[index];
                      return _MessageTile(message: item);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> _send(BuildContext context) async {
    final vm = context.read<ChatViewModel>();
    final targetIdRaw = _targetUserController.text.trim();
    final message = _messageController.text.trim();
    final targetUserId = int.tryParse(targetIdRaw);

    if (targetUserId == null || targetUserId <= 0 || message.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Completa userId destino y mensaje.'),
        ),
      );
      return;
    }

    await vm.sendToUser(targetUserId: targetUserId, message: message);
    _messageController.clear();
  }
}

class _MessageTile extends StatelessWidget {
  final ChatMessage message;

  const _MessageTile({required this.message});

  @override
  Widget build(BuildContext context) {
    final bgColor = message.fromMe
        ? Theme.of(context).colorScheme.primaryContainer
        : Theme.of(context).colorScheme.surfaceContainerHigh;
    final align = message.fromMe ? Alignment.centerRight : Alignment.centerLeft;
    return Align(
      alignment: align,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment:
              message.fromMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            Text(message.message),
            const SizedBox(height: 4),
            Text(
              message.createdAt.toLocal().toString(),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
