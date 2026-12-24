# Spec: A construction survives a refresh, and can be sent as a link

Written 2026-12-24 from [intent](intent.md) · Status: [plan](plan.md) approved 2026-12-24

The intent was accepted with its six defaults. They are requirements 3, 4, 6, 9, 10 and 12 below.

## Requirements

**Keeping**

1. **After a refresh the tab shows what it showed**: the objects, the document settings (axes, grid, snap), the pan, zoom and rotation, and whether it was in the space view.
2. **A duplicated tab starts as a copy and is separate from then on.** So does a tab the browser restores. Neither needs anything from the app beyond requirement 1: see "One slot per tab" below.
3. **The camera of the space view comes back where it was** (tilt and height), not at the oblique preset a file opens in.
4. **The undo history does not come back.** The construction is restored with an empty history, as after File > Open.
5. **Nothing else of the session comes back**: the selection, the tool, the active plane (the base plane is active), the open panels and the prover's run.
6. **A stored construction lives as long as the browser keeps the tab's session.** The app offers no list of earlier constructions.
7. **A stored copy that cannot be read** gives an empty construction and a notice that says so, with an action that downloads the unreadable copy as it is. The next refresh starts clean.
8. **With no store, or a store that refuses a write**, the app works as it does today and says nothing.
9. **File > New asks before discarding, as now.** New, Open and Save are otherwise unchanged; the construction that New or Open puts on screen is the tab's stored one from then on.

**The link** (stage 2, best effort)

10. **The address does not change while the user draws.**
11. **File > Copy link** puts a URL on the clipboard that holds the whole document: what File > Save would write, so the objects, the settings and the 2D view, and no camera.
12. **Opening the URL shows that construction** in any browser, with no server involved. The payload is then removed from the address, and the construction is the tab's own: a refresh brings back the user's later work.
13. **A link never replaces work without asking.** If the tab already holds a construction that is not empty, the app asks first, whether the link arrived with a page load or was pasted into the address bar of a running tab. Declining keeps the tab's construction; the payload is removed either way.
14. **A link that would be longer than 8,000 characters is not made.** The app says so and points at File > Save.
15. **A link that cannot be read** shows the dialog a bad file shows, and changes nothing.

Unchanged: the `.rgl` format and every fixture; `lib/domain/`; the native platforms and the VM test suite, where there is no store.

## Design

### One slot per tab

The stored copy lives in the browser's **`sessionStorage`**, under one key, `regula.document`. This store is per tab. The browser keeps it across a refresh, copies it into a duplicated tab, and brings it back with a restored tab. Requirements 1, 2 and 6 are therefore the browser's behaviour and not the app's: there are no document ids, nothing in the URL, no detection of a duplicate, and nothing to clean up when a tab closes.

The key carries the app's name because the origin (`stevesuave.github.io`) is shared with every other project published there.

*Rejected: `localStorage` or IndexedDB, keyed by an id in the URL.* It survives a closed tab, which the intent does not ask for. It also makes a duplicated tab share its original's id, so the two write over each other until one notices and forks; and it leaves copies behind that something has to list or delete.

*Rejected: the document in the URL as it is drawn.* Intent question 5.

### What is stored

```json
{ "regula": 1,
  "document": { …what encodeDocument writes… },
  "view": { "space": true, "tilt": 0.96, "panZ": 0 } }
```

`document` is the codec's output, written without indentation and read by `decodeDocument`, with its own `version` and migrations. `view` is what a file deliberately leaves out. It is read leniently: a missing or malformed `view` means the planar view. `regula` is the wrapper's own number and only ever means "this shape".

On restore the viewport is the document's, with `tilt` and `panZ` added. `enterSpaceView` is not called, since it is what moves the camera to the preset.

### When it is written

A `DocumentKeeper` in `lib/application/persistence/` listens to the four providers that make up the document (`constructionProvider`, `viewportProvider`, `documentSettingsProvider`, `spaceViewProvider`) and writes **300 ms after the last change**. A drag, a pan or a pinch changes them every frame, so nothing is encoded or written until the gesture rests. It also writes at once when the page is hidden or left (`AppLifecycleState.hidden`, and `pagehide` on the web), which covers a refresh inside the 300 ms.

A write that throws (quota, private mode) is swallowed and the keeper stops trying for the session.

### The store

`DocumentStore` is three methods over strings: `read`, `write`, `clear`. It has a `sessionStorage` implementation and an empty one, chosen by conditional import as `event_loop_yield.dart` does, and a provider that tests override with one held in memory. `package:web` becomes a direct dependency; it is already in the lock file.

### Starting up

`main()` builds the `ProviderContainer` itself, reads the store, and applies a readable copy to the providers before `runApp`, so the first frame is the restored figure and not an empty canvas followed by it. Setting the providers moves out of `_openConstruction` into one function in `lib/application/`, which Open, restore and the link all call.

What has to be said to the user (requirement 7, or the intersection repair report a decode can produce) is left in a provider that `EditorScreen` reads after its first frame.

An unreadable copy is moved to `regula.document.rejected`, so the keeper's next write does not destroy it and the notice's Download action still has it.

### The link

`https://…/regula/#c=<payload>`, where the payload is the compact document, raw-deflated, in base64url. It is in the **fragment** because the fragment is never sent to the server, and GitHub Pages has no rewrite rules for a path.

- **Compression** is the browser's `CompressionStream('deflate-raw')` on the web and `dart:io`'s `ZLibCodec(raw: true)` elsewhere, behind the same conditional import. Both read each other's output, and one fixed vector is checked on both sides. *Rejected: `package:archive`*, a new dependency and more wasm for what the platform has.
- **Arriving.** The fragment is read once at startup, and from `popstate` in a running tab (below). Decoding and the question of requirement 13 happen after the first frame. The payload must end up in neither the address nor the history.
- **The length cap** is on the whole URL. From the intent's measurement, 8,000 characters is around 200 objects.

**Flutter's own URL handling, measured 2026-12-24** (plan, step 1). `main()` still sees the whole fragment; Flutter takes it out of the address, and out of the history, when the app starts. A link pasted into a running tab is pushed as a route, and with no routes in `MaterialApp` that throws. So:

- **At startup** the payload is read in `main()`, before the Flutter binding exists.
- **In a running tab** a `popstate` listener, registered before the Flutter binding exists so that it runs first, takes the payload and stops the event. A `WidgetsBindingObserver` was tried first: it avoids the error, but Flutter has by then remembered the fragment and writes it back into the address.

*Rejected: `setUrlStrategy(null)`*, this spec's first fallback. The payload then stays in the address, and the browser's Back no longer closes an open menu or dialog: it leaves the page.

The history entry the browser made for a pasted link cannot be deleted. It is emptied, marked, and stepped back from.

## Intent constraints → how each is met

| Constraint | How |
|---|---|
| The stored copy goes through the codec | `document` is `encodeDocument`'s map and is read by `decodeDocument`. Tested by storing every fixture and reading it back |
| Storing never slows a drag | No write inside a gesture: the 300 ms rest. Tested with a fake clock, and timed on the largest fixture |
| An unreadable copy is not a dead end | Requirement 7. Tested with truncated JSON, a wrong shape, and a `version` from the future |
| A full or missing store | Requirement 8. Tested with a store that throws on write, and with the empty store |
| A link is read like a file from a stranger | The same `decodeDocument`, the same `FormatException` dialog, the same repair report; requirement 13 |
| `lib/domain/` untouched | Everything is in `lib/application/persistence/`, a provider, and `lib/main.dart` |
| Tests and other platforms unaffected | The empty store is the default off the web. The existing suite runs unchanged |

## Areas of concern

- **Session restore differs between browsers.** Chrome and Firefox bring `sessionStorage` back with a restored tab. Safari on iOS drops it when it evicts a background tab under memory pressure. The intent says "as far as the browser allows", and this is where that limit is. If it turns out to matter on a phone, the answer is a second copy in `localStorage`, which is a new intent.
- **A link opened from inside the app's own tab** (`window.open` without `noopener`) inherits that tab's `sessionStorage`. Requirement 13 then asks the question, which is the right outcome.
- **Two builds.** A tab restored by an older cached build can meet a copy written by a newer one. The codec refuses a higher `version`, and requirement 7 keeps the copy.
- **Copying needs a user gesture** in the browser. The menu item is one.
