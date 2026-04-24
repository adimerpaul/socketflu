class ChatMessage {
  final String message;
  final DateTime createdAt;
  final bool fromMe;

  const ChatMessage({
    required this.message,
    required this.createdAt,
    required this.fromMe,
  });
}
