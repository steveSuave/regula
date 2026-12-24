# Intent: A construction survives a refresh, and can be sent as a link

Author: SLevantis, drafted with Claude · Status: drafted 2026-12-24, **not accepted**

## Problem

In the browser a construction exists only in the tab's memory. The one way to keep it is File > Save, which downloads a `.rgl`. Everything else loses it, and without a warning:

| What the user does | What happens today |
|---|---|
| Refreshes the page, by habit or because a new build was deployed | An empty construction |
| Duplicates the tab, to try a variation next to the original | The copy is empty |
| Closes the tab, or the browser restores its tabs after a restart | An empty construction |
| Opens a `.rgl`, works on it, refreshes | An empty construction: the file has to be opened again, and the work since is gone |
| Wants to show someone a figure | Saves a file, sends it by some other means, and the other person opens it through File > Open |

The app keeps no notion of a document beyond the objects on screen. It does not know whether the construction has been saved, and nothing identifies it from one page load to the next (`_newConstruction`, `_openConstruction` and `_saveConstruction` in `lib/main.dart` are the whole of it). The only thing it stores in the browser is the theme choice.

## Proposed outcome

1. **A refresh brings back the construction that was on screen**: its objects, its document settings and its view, whether it was opened from a file or drawn from nothing.
2. **A duplicated tab opens on a copy of the same construction.** From then on the two tabs are separate documents: work in one does not change or overwrite the other.
3. **A tab that the browser restores, after a restart or a "reopen closed tab", comes back the same way**, as far as the browser allows.
4. **None of this asks anything of the user.** There is no button to press and no prompt to answer. File > Save and File > Open keep working as they do, and a saved `.rgl` stays the durable copy.
5. **Best effort: a construction can be sent as a link.** A menu item copies a URL, and opening that URL anywhere shows the construction, with no server involved. This part is dropped or deferred if it turns out not to be simple (see the measurement below).

**Not in this intent**

- Accounts, a server, or sync between devices.
- A library of stored constructions to browse, rename or delete.
- Two people editing one construction at once.
- Android and iOS as native apps. They lose the construction the same way when the system kills them, and may get this later, but the intent is judged in the browser.
- A change to the `.rgl` format.

## Affected users and systems

- Everyone who uses the deployed web app, on a phone as well as a desktop.
- `lib/application/persistence/` (a store next to the file dialogs), the providers that hold the document (`constructionProvider`, `viewportProvider`, `documentSettingsProvider`, `spaceViewProvider`), and the three File actions in `lib/main.dart`.
- `web/` and the deployment, only if the link needs something from them. The app is served from a subpath (`/regula/`) by GitHub Pages, which has no rewrite rules, so anything in the URL has to live in the query or the fragment.
- The save format does not change: what is stored and what a link carries is the document the codec already writes.

## Constraints

- **The stored copy goes through the codec**, with its `version` field, so a construction stored by an older build opens in a newer one by the same migrations a file does. Nothing is stored in a second format.
- **Storing never slows a drag.** Preview frames are not written; a write follows a finished command, or a pause.
- **A stored copy that cannot be read is not a dead end.** The app starts on an empty construction and says so. It does not fail to start, and it does not loop on the same bad data at the next refresh.
- **A full or unavailable browser store** (private mode, quota) leaves the app working exactly as it does today.
- **A link is read like a file from a stranger**: the same decoder, the same refusals, the same repair report. Opening a link never silently replaces work the tab already holds.
- **`lib/domain/` is not touched** by storage or URLs.
- **The test suite and the other platforms are unaffected**: with no store present, the app behaves as now.

## What was measured (2026-12-24)

Whether a whole construction fits in a URL decides if the link is simple. Four of the largest fixtures, written without indentation, gzipped and base64url-encoded:

| Fixture | Objects | `.rgl` on disk | In a URL |
|---|---|---|---|
| `locus3.json` | 18 | 11.7 KB | 1.5 KB |
| `locus-hyperbola-chords.rgl` | 17 | 12.1 KB | 1.6 KB |
| `provoleas2.json` | 27 | 17.3 KB | 2.2 KB |
| `v1/kitchen-sink-v1.json` | 56 | 34.4 KB | 1.8 KB |

So a construction of ordinary size is a link of about 2 KB, which browsers and most chat and mail clients carry. A figure with several hundred objects would be longer than some of them accept, and the app would have to say so instead of producing a link that breaks.

## Open questions

Each has a default that the spec takes unless the answer here is different.

1. **Does the undo history survive a refresh?** Default: no. The construction comes back, with an empty history. Keeping it means storing commands, which have no codec today.
2. **Does the 3D camera come back?** The file carries no camera, and a document of space opens in the oblique preset. Default: after a refresh the camera is where it was, since a refresh that turns the figure round reads as a loss. A link carries no camera, like a file.
3. **How long is a stored construction kept after its tab is gone?** Default: the browser's own tab restore is the only way back, and nothing else is offered. The alternative is a "Recent" list, which this intent leaves out.
4. **Does File > New still ask before discarding?** Default: yes, unchanged.
5. **Does the URL change as the user draws?** Default: no. The address stays the app's plain address during work, and a link exists only when the user asks for one. A URL that always holds the construction would make every bookmark and every copied address a share, at the price of a 2 KB address that changes with each command.
6. **What does a link do in a tab that already holds a construction?** It can only arrive as a fresh page load, so the default is that it opens as that tab's document and the link's payload is then taken out of the address, so that a refresh brings back the user's later work and not the link's original.
