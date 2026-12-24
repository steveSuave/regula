/// The arm of `link_arrival.dart` for every platform but the web.
library;

Uri? pageAddress() => null;

void listenForLinks(void Function(String payload) onPayload) {}
