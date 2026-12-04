import 'travel_chat_resolve_stub.dart' if (dart.library.io) 'travel_chat_resolve_io.dart'
    as resolve;

/// Derleme: `--dart-define=TRAVEL_CHAT_API_URL=http://192.168.1.5:8787`
String travelChatbotBaseUrl() {
  const fromEnv = String.fromEnvironment('TRAVEL_CHAT_API_URL');
  if (fromEnv.isNotEmpty) {
    return fromEnv;
  }

  final host = resolve.defaultChatHost();
  return 'http://$host:8787';
}
