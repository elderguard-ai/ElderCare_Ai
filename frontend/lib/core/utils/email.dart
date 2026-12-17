/// Lightweight form validation. Delivery still requires a reachable mailbox.
bool isOptionalEmailValid(String value) {
  final email = value.trim();
  return email.isEmpty ||
      (email.length <= 255 && RegExp(r'^[^\s@.]+(?:\.[^\s@.]+)*@[^\s@.]+(?:\.[^\s@.]+)+$').hasMatch(email));
}
