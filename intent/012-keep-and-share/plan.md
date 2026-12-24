# Plan: A construction survives a refresh, and can be sent as a link

Written 2026-12-24 from [spec](spec.md) · Status: built 2026-12-24, not merged · Branch: `intent-012-keep-and-share`

Two stages. Each is merged to `main` when complete, which deploys it. Stage 1 is the intent; stage 2 is its best-effort part and is dropped, with the reason recorded here, if step 1 or step 8 shows it is not simple.

## Files that change

| File | Change |
|---|---|
| `lib/application/persistence/document_store.dart`, `document_store_web.dart`, `document_store_none.dart` | The store and its two implementations, by conditional import |
| `lib/application/persistence/stored_document.dart` | The wrapper: encode, and a decode that returns a document, or the reason it could not |
| `lib/application/persistence/document_keeper.dart` | Listens, waits 300 ms, writes; `flush` |
| `lib/application/persistence/apply_document.dart` | Sets the four providers and clears the prover: the body of today's `_openConstruction` |
| `lib/application/providers/document_store_provider.dart`, `startup_notice_provider.dart` | The store for tests to override; what startup has to tell the user |
| `lib/main.dart` | `main()` restores before `runApp`; Open and New go through `apply_document`; the notice; flush on `hidden` |
| `pubspec.yaml` | `web` as a direct dependency |
| Stage 2: `lib/application/persistence/document_link.dart`, `deflate.dart`, `deflate_web.dart`, `deflate_io.dart`, `link_arrival_web.dart` / `_none.dart` | The payload, the two compressors, the fragment at startup and the `popstate` of a pasted link |
| Stage 2: `lib/main.dart`, `lib/presentation/shortcuts/shortcut_table.dart` | File > Copy link; the arrival question |
| `test/application/persistence/` | One test file per source file above |
| `test/presentation/keep_document_flow_test.dart`, stage 2 `link_flow_test.dart` | A second container over the same store, standing in for a refresh; the arrival question |
| `test/web/document_store_web_test.dart`, stage 2 `deflate_web_test.dart` | The real `sessionStorage`; the browser's compressor against the fixed vector |
| `docs/DECISIONS.md` | "One slot per tab", and the link's form, each in the commit that makes it true |
| `intent/README.md` | Status |

## Order of work

**Stage 1: keeping**

1. **Baseline and two measurements.** Analyze, VM suite, browser suite, counts recorded here. Then, on a release build in headless Chrome, before any design rests on them:
   - what the app does when loaded at `…/#c=abc`: the address afterwards, the console, and whether `hashchange` reaches the page. This picks between the spec's three forms for the link;
   - `encodeDocument` plus `jsonEncode` on the largest fixture, in milliseconds, in wasm. This confirms a write is affordable at the end of a gesture.
2. **The store**, with its browser test: write, read, clear, a write that throws.
3. **The wrapper**, tests first: every fixture round-trips; `view` missing or malformed reads as planar; truncated text, a wrong shape and a future `version` each return a reason and throw nothing.
4. **`apply_document`**, extracted with no change in behaviour. The existing Open and New tests are the check.
5. **The keeper**, tests first with `fake_async`: no write during a run of changes, one write 300 ms after it, `flush` writes at once, a throwing store is tried once.
6. **Startup**: `main()` restores; the unreadable copy is moved aside and the notice offers the download. Flow tests: draw, rebuild the app over the same store, same figure and camera and an empty undo stack; File > New then a rebuild gives the empty construction; a planted bad copy gives the notice once.
7. **Gate, then a look** on the release build in headless Chrome, desktop with a mouse and phone size with touch: draw and refresh; open a fixture of space, turn it, refresh; refresh during a drag. Duplicating and restoring a tab cannot be driven headlessly, so they are looked at in a real Chrome and a real Firefox, through the extension if it is connected and otherwise by the user. DECISIONS, merge, check the runs.

**Stage 2: the link**

8. **The payload**, tests first: every fixture round-trips through deflate and base64url on the VM; the fixed vector; the 8,000 cap; garbage in gives a `FormatException`. The browser's compressor against the same vector in `test/web/`.
9. **Copy link** in the File menu, with the refusal of requirement 14.
10. **Arrival**: at startup and in a running tab. A pasted link must not stay in the history. Flow tests: into an empty tab it opens without a question; into a tab with work it asks, and both answers are checked; the payload is gone from the address afterwards; a bad payload shows the file dialog and changes nothing.
11. **Gate, then a look**: copy a link from one headless tab, open it in a second; paste it into the address bar of a tab that holds work; send one through a mail client and a chat client and open what arrives. DECISIONS, merge, check the runs, close the intent.

## Risks

| Risk | Answer |
|---|---|
| Flutter's URL handling fights the fragment | Measured in step 1: it does, and the spec says how the link lives with it |
| A browser does not copy `sessionStorage` into a duplicated tab | Step 7 looks in Chrome and Firefox. Safari is checked if a machine is at hand, and recorded as not looked at if not |
| `pagehide` or `hidden` does not fire before a refresh in some browser | The 300 ms write has usually happened already. Step 7 refreshes inside the window to see what is lost |
| Moving the provider-setting out of `main.dart` changes Open | Step 4 is its own commit with no new behaviour, checked by the existing tests |
| The first frame after a restore shows an empty canvas | The restore is done on the container before `runApp`. Step 6's flow test reads the first frame |
| `CompressionStream` is missing in a browser that runs the wasm build | Any browser with wasm GC has it. If one does not, Copy link is hidden there and an arriving link says it cannot be read |

## Progress

**Step 1, done 2026-12-24.** Baseline: analyze clean, VM suite 4,610, browser suite 20.

Encoding (`encodeDocument` plus `jsonEncode`, release wasm, headless Chrome, 200 runs; the browser's clock is coarse, about 0.1 ms):

| Fixture | Objects | First | Median | p95 |
|---|---|---|---|---|
| `v1/kitchen-sink-v1.json` | 56 | 1.3 ms | 0.1 ms | 0.4 ms |
| `provoleas2.json` | 27 | 0.2 ms | 0.1 ms | 0.2 ms |
| `locus-hyperbola-chords.rgl` | 17 | 0.1 ms | under 0.1 ms | 0.1 ms |

A write at rest is affordable. The `sessionStorage` call itself was not timed.

The fragment, on the real app in three variants (link at load, link pasted into the running tab, then Back with the File menu open):

| Variant | At load | Pasted | Back |
|---|---|---|---|
| Flutter's default | `main()` sees it, then the address is clean | Throws a null check error | Closes the menu |
| `urlStrategy = null` | Payload stays in the address | No error | Menu stays open, the page moves |
| Default plus an observer registered before `runApp` | As default | The observer gets `c=…`, no error | Closes the menu |

The third is chosen. **Gotcha for step 10:** the pasted link survives as a forward history entry, and that Back left the address on `#c=…`.

**Steps 2 to 6, done 2026-12-24**, on the branch. Gate: analyze clean, VM suite 4,652, browser suite 24.

Departures from the table of files:

- No `document_store_provider.dart`: `main()` hands the store to `restoreDocument` and to the keeper, and a test passes its own. `restore_document.dart` is the file that was missing from the table.
- A store that refuses a write is also **cleared**. Left alone, it would bring back an older figure at the next refresh, which is not "as it does today".

**Step 7, partly done 2026-12-24.** Release build, headless Chrome, a mouse at 1280×800 and touch at 400×800:

| Look | Result |
|---|---|
| Three points drawn, refresh | Same figure, empty undo |
| `cube_section.rgl` planted in the slot, turned by a drag, refresh | Pixel-identical, camera included |
| Refresh in the middle of a drag, inside the 300 ms | The dragged position is kept |
| `provoleas2.json` planted, pinched by touch, refresh | Pixel-identical |
| A truncated copy | Empty canvas and the notice; the copy is set aside |

Tabs, in a separate Chrome with a throwaway profile, where a small extension calls the browser's own `chrome.tabs.duplicate` and `chrome.sessions.restore` (loaded with `Extensions.loadUnpacked` over `--remote-debugging-pipe`):

| Look | Result |
|---|---|
| Duplicate a tab with three points | Opens with the same three |
| Draw in the copy, then in the original | Neither changes the other |
| Close the copy, reopen the closed tab | Comes back with its own four points |
| Quit Chrome, start it with its last session | Both tabs come back, each with its own figure |

The same four in Firefox 162, headless, driven over Marionette, with the same results. Its evidence is what the tabs stored and drew; captures of a second tab come out blank there. **Safari has not been looked at.**

**Steps 8 to 11, done 2026-12-24**, on the branch. Gate: analyze clean, VM suite 4,682, browser suite 28.

Departures:

- **No route observer.** Step 1 chose one, but Flutter would still have remembered the fragment as its route name and written it back into the address. `listenForLinks` registers a `popstate` listener before the Flutter binding exists and stops the event, so Flutter never hears of a link. The emptied history entry is marked, since going Forward onto it would otherwise push a second editor.
- **Order, not capture**, is what puts that listener first: Chrome calls the window's listeners in the order they were added. `test/web/link_arrival_web_test.dart` holds this.
- **No shortcut** for Copy link, so `shortcut_table.dart` is unchanged. The free chords are the browser's own.
- **A refused copy** offers the link in a dialog with a Copy button. A browser that wants the copy inside the tap itself may refuse the first one, because compressing is asynchronous.
- `dart:io` gives the beginning of a stream that was cut short where a browser throws. The JSON after it fails either way.

| Look, release build | Result |
|---|---|
| Copy link, open it in a second window and at phone size (Chrome) | The figure opens, the address is plain; 598 characters for three points |
| Draw one more there, refresh | The later work comes back, not the link's original |
| `locus3.json` as a link pasted over work | Asks; Keep mine keeps, Replace replaces |
| Back with the File menu open, then Forward | Closes the menu; nothing arrives again; the address stays plain |
| A broken link | The dialog; nothing changes |
| Open, broken link and Forward in Firefox | The same |

**Not done:** sending a link through a mail client and a chat client, which needs a person and the deployed address; Safari; the merge.

**Seen, and left as the spec has it:** a link carries the sender's pan and zoom, so a figure drawn on a wide screen can open mostly outside a phone's. File > Open does the same, and Fit brings it back.
