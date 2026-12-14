enum Sender { user, bot }

class ChatMessage {
  final String message;
  final Sender sender;

  ChatMessage({
    required this.message,
    required this.sender,
  });
}
