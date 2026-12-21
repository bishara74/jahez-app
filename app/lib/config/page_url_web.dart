import 'dart:js_interop';

@JS('history.state')
external JSAny? get _state;

@JS('history.replaceState')
external void _replaceState(JSAny? state, String title, String url);

/// Drops `?reset=…` or `?payment=…` from the address bar once it has been dealt with,
/// so reloading the page doesn't open a used link again.
void clearPageQuery() => _replaceState(_state, '', Uri.base.path);
