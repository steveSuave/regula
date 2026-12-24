/// The page's address, as far as links to constructions go (intent 012).
///
/// A **conditional import, never a runtime check**, as
/// `event_loop_yield.dart` explains.
library;

import 'link_arrival_none.dart'
    if (dart.library.js_interop) 'link_arrival_web.dart'
    as platform;

/// The app's own address, which a link is made from; null where there is
/// none, and so no links.
Uri? pageAddress() => platform.pageAddress();

/// Calls [onPayload] with the payload of the link the page was loaded with,
/// if it was, and with that of every link pasted into the running tab.
///
/// Each is taken out of the address and out of the tab's history first. Has
/// to be called before the Flutter binding exists: see the web arm.
void listenForLinks(void Function(String payload) onPayload) =>
    platform.listenForLinks(onPayload);
