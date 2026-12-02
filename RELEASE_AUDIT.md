# Release audit — 1.6 (7)

Initial code review completed on 25 October 2026; drawing follow-ups continued on 26 October 2026. Existing uncommitted work was preserved. This pass focused on drawing reliability, backup and recovery, the canvas bridge, secondary features, and resource packaging. No simulator, full build, or test suite was run.

## Issues fixed

| Area | Problem and resulting behavior |
| --- | --- |
| Opening and copying drawings | Disk reads could miss a queued save and reopen or duplicate stale artwork. Reads now prefer the latest in-memory state. Copies also retain their progress. |
| Backup export | Unreadable drawings were silently omitted, and an older disk thumbnail could win over the current preview. Export now fails rather than silently producing an incomplete backup and prefers the current preview. |
| Backup import | Repeated IDs inside a backup could produce duplicate gallery entries. An ID already in Recently Deleted could also be imported again. Restore now deduplicates across all three sources. |
| Backup validation | Unsupported versions and malformed drawing containers were accepted. They are now rejected before import; the canvas also validates imported containers and finite stroke coordinates. |
| Recently Deleted | Opening a restored drawing could race its file move. Its state is now cached before the drawing is listed. Late preview callbacks cannot attach a preview to a deleted drawing. |
| Multiple windows | A canvas could recreate a drawing deleted from another window. Deleted IDs now reject late saves, and an affected canvas returns to the library. |
| Delete All | Both indexes were rewritten for every drawing. The operation now batches file moves and writes each index once. |
| Disk-write failures | Normal drawing, copy, preview, metadata, and backup-import writes could fail silently. Failures now offer a localized retry using the latest cached content. Keep the app open until a failed save is resolved; the cache is not durable storage. |
| My Name | Changing the artist name changed the letter shapes of existing drawings. New saves now include the name that generated the page. Older drawings without this field use the current name until saved again; their original name cannot be recovered from the previous format. |
| Done | An unresponsive WebKit snapshot could leave Done disabled indefinitely. Snapshot requests now time out, report an error, and ignore late callbacks from cancelled requests. |
| Color mixer | Fixed-width pots overflowed narrow screens, and controls could be unreachable in landscape. The row now adapts to width and the content scrolls. |
| Art Show | Slides kept advancing while inactive, and the idle timer remained disabled during breaks. Playback now pauses with scene activity and breaks; speed changes restart the slide timer. |
| Printing | Provisional-load failures or a terminated WebKit process could leave the printer permanently busy. Failure handlers and a timeout now clear the request. |
| Release metadata | Both project definitions now use version 1.6, build 7, matching What's New. |

The three new save-recovery strings have entries for English, German, Spanish, French, Italian, Japanese, Brazilian Portuguese, Romanian, and Simplified Chinese. These translations still deserve native-speaker review alongside the existing unreleased strings.

## Lightweight verification

- All app Swift sources passed `swiftc -typecheck` in Swift 5 mode targeting the iOS 17 simulator, using the installed iOS Simulator 27.1 SDK.
- The embedded canvas JavaScript passed `node --check` after substituting its Swift interpolations. This checks syntax, not browser behavior.
- All 203 bundled SVG files parsed as XML and have Resources build-file entries. All app Swift files have Sources build-file entries.
- Asset-manifest image filenames resolve. Localization catalogs parse as JSON.
- The Xcode project, Info.plist, and privacy manifest passed `plutil -lint`. `git diff --check` passed.

## Drawing-experience follow-up

- Short strokes retain their path instead of collapsing to a dot on lift. The final pointer position is retained even below the normal sample spacing.
- Pencil lift keeps the last pressure width. Live prediction is bounded to the next display frame and a short distance to reduce visible overshoot; its perceived feel still needs a Pencil check.
- Brushes and erasers now reach 2-point widths, with a 6-point Small preset. Stamps retain their previous minimum. Brushes, erasers, and stamps remember sizes independently.
- Eraser drags can cross coloring regions while the separate outline layer remains intact. Tapping still clears a region's fill. Erasing a completely untouched page does not create white artwork.
- Bucket drags consume coalesced input and sample between positions, including the lift position. Fast sweeps can fill small intervening parts and remain one undo action.
- Saving, backgrounding, and resizing settle the current stroke or bucket drag before persisting or changing coordinate transforms. Losing pointer capture also ends the current input.
- Undo during a stroke removes that stroke and supports redoing it, instead of discarding the current stroke and also undoing the previous one.
- Three-finger gestures retain all contacts until lift, while only two contacts control zoom. Cancelled gestures cannot trigger undo or redo.
- A slow stroke that has moved beyond the tap threshold cannot be interrupted by the long-press color dropper.

The updated Swift sources passed typechecking again. The updated embedded JavaScript passed syntax checking. Temporary, isolated Node checks exercised the actual source functions for short marks, final endpoints and pressure, continuous bucket fill and grouped history, active-stroke undo/redo, third-finger zoom isolation, and eraser behavior. No test files were added to the project. These checks do not verify WebKit event delivery or real Pencil latency.

### Zoom and tool transitions

Pencil and mouse input that starts while a zoom map is rebuilding is now queued rather than ignored. Positions are recorded in picture coordinates using the visible CSS transform, including during an animated zoom, and replayed after the new map is ready. The queue retains the original tool settings and gesture boundaries, thins excessive move history, and preserves undo/redo/reset in their original order between marks. Background persistence is repeated once buffered input lands. Snapshot preparation settles any stroke that became active while awaiting the map.

A Pencil arriving during a finger gesture takes priority and commits the visible zoom before applying its marks. Secondary mouse buttons no longer draw. Selecting a different drawing tool now closes the size picker; tapping the selected tool again opens it.

The Swift sources passed typechecking after these changes. JavaScript syntax and temporary source-function checks passed for visible zoom coordinates, changed view transforms, original paint restoration, command ordering between two buffered strokes, pointer release, and delayed background flushing. These checks use isolated inputs and do not establish real WebKit/Pencil event behavior. The next device check should specifically draw immediately after a pinch, touch the screen with a palm before the Pencil lands, and use undo between quick marks after zooming.

### Browser rendering and color pickup

A temporary localhost preview loaded the complete embedded canvas script with a simple paper SVG, outside the iOS app. The browser reproduced a color-dropper bug: a visible highlighter stroke returned no color because its 40% opacity fell below the 50% hit threshold. The threshold now accepts translucent ink. Hit detection shares the rendered paths for regular strokes and shaped stamps, respects dotted/dashed/chalk gaps, and includes stamp tips. The magic brush returns the hue under the pointer instead of its unrelated selected paint color.

The same preview exposed a second issue: undoing a regional stroke could change existing stamp edges when the stamp was replayed through that region's mask. Undo now performs a full ordered redraw when unclipped stamps or eraser marks are present; otherwise each affected region is redrawn once. In the rendered overlap sample, undo now restores exactly the original RGBA pixels (previously 27 pixels differed, with a maximum visible channel difference of 16/255).

Observed browser results:

- Highlighter pickup: `#FF0000`, replacing the previous missing result.
- Pickup in a dotted blue line's gap: the underlying red `#FF0000`.
- Pickup at a green star's tip: `#00AA00`.
- Pickup on a magic stroke: its visible `#F42525` rather than the selected blue.
- Synthetic pen input through the actual canvas handlers during animated zoom: one stroke at the expected picture coordinates, preserved through undo/redo, with an empty input queue afterward.
- A native browser mouse drag rendered and increased the persisted stroke count from one to two.

Swift typechecking, JavaScript syntax checking, and the earlier isolated drawing checks also passed. The preview used real browser rendering and mouse input, but does not verify physical Pencil input, iOS touch delivery, or the SwiftUI screen layout. A screenshot is saved in this chat's visualization directory as `drawing-canvas.png`.

### History, stamps, and replay continuity

Letter and number stamp cursors now persist with a drawing. Reopening continues the sequence, while Start Over starts from the beginning; undoing Start Over restores the cursor, original replay order, and picture. Number sequences in older files can be inferred from their last recorded number trail. Older letter-stamp files without cursor metadata begin their sequence at the start until a new cursor is saved.

Personalized letter stamps now segment graphemes and normalize text, keeping a combined accented character or an emoji family together instead of splitting it into separate stamps. The canvas HTML explicitly declares UTF-8.

Fill actions and bucket sweeps remember their previous and next replay positions. Undo and redo restore those positions rather than moving restored fills to the end of the replay timeline. Magic Fill waits for buffered input and settles the current stroke before filling.

Replay now previews partial strokes on the live layer and commits each stroke once. This prevents repeated partial strokes from accumulating opacity in highlighter and watercolor brushes. Ending replay also clears its live preview.

The temporary browser preview verified that a saved drawing resumed with the next letter `B` and number `2`; Start Over reset both sequences; undo restored the serialized picture exactly; undo/redo retained fill order; a family emoji plus a combining-accent letter yielded two stamp characters; and a replayed highlighter retained alpha 102/255 before and after replay. Swift typechecking, JavaScript syntax, and earlier isolated drawing checks passed. Screenshot: `drawing-history.png` in this chat's visualization directory.

### Controls and input boundaries

The canvas now has explicit drawing, control-dismissal, and blocked modes. A contact outside an open palette or size picker dismisses the controls without painting; additional contacts in that gesture remain ignored until lift. Existing strokes are settled when controls open. Saving, leaving, a mixer, a dialog, a break, or an inactive scene blocks new input. Buffered marks that started before blocking are still applied and saved. A pinch in progress is committed before blocking, and input resumes cleanly afterward.

SwiftUI drawing controls, keyboard shortcuts, menu commands, Pencil actions, and shake actions use the same availability condition. Leaving has its own state so the canvas cannot accept new marks while its final preview is being captured. Undo and Done become available during the first live mark or queued mark, while Redo is suppressed until that new mark is resolved. Cancelling a stroke restores the appropriate history availability.

The portrait size slider can shrink on narrow screens. The eraser slider now has a specific accessibility label, localized in all nine supported catalog languages.

Browser checks passed for dismissal without ink (including a second joining contact), Undo availability during a live mark, preservation of an interrupted stroke, suppression of new blocked ink, resumed drawing, queued Undo availability, and preservation of a queued stroke when blocking begins during zoom. Swift typechecking and lightweight syntax/logic checks passed; the final Swift guards were also parsed after their addition. The SwiftUI sheet and keyboard behavior still needs an iOS device check. Screenshot: `drawing-input-modes.png` in this chat's visualization directory.

### Clean captures and preview ordering

All captures now hide transient guides together: number labels, missing-part flashes, fill-hover tints, mirror guides, the brush/stamp cursor, and the color-picker bubble. A counted CSS mode also covers guides created after a capture begins, including asynchronously built number labels. Overlapping preview and Photos captures restore guides only after both finish. A stalled capture releases its guide suppression after ten seconds, and a capture whose guide setup failed or expired is skipped.

Export preparation cancels pending missing-part flashes. Filling a highlighted region removes that region's flash immediately, and clearing the page removes all flashes.

Native capture callbacks carry the canvas render generation. A callback from before a reload cannot publish a preview or restore guides in the replacement document. Successful preview results are applied in request order, so a slower older result cannot overwrite a newer successful preview; an older result can still be used if the newer request failed.

Browser checks passed with active hints and number labels for hiding all guides, hiding newly rebuilt labels, maintaining hiding through overlapping captures, restoring labels afterward, removing the hint on a newly colored part, and clearing hints during export preparation. Swift typechecking and the earlier lightweight JavaScript checks passed. The browser checks verify canvas/CSS behavior; native WKWebView callback ordering and Photos export still need a device check. Screenshot: `drawing-capture-guides.png` in this chat's visualization directory.

### Stamp bounds and live clearing

Browser rendering exposed ink outside the clear/copy rectangle for the rain-cloud stamp (215 pixels in the measured sample). Rotated trails also exposed the same issue for the paper plane, cake, and magnifier. This could leave live-stamp fragments behind or crop mirrored copies and hover previews.

Hover previews and stroke bounds now share a conservative stamp reach that includes outlines and tilted corners. Stamp artwork and size are unchanged; the transparent working rectangle has more room.

At the 46-point size, the browser found no ink outside the updated bounds for 50 single stamps, 50 two-stamp trails, 11 brush styles, and six text samples (including wide Latin letters, accented text, an emoji family, Devanagari, CJK, and the number 10). Cancelling the live trails for the four affected stamp types left zero residual pixels in the inspected area. Swift typechecking, JavaScript syntax, earlier drawing checks, and diff whitespace checks passed. Screenshot: `drawing-stamp-bounds.png` in this chat's visualization directory.

### Pressure response and fine detail

A lightweight browser measurement found drawing-call medians of roughly 0.2 ms for a 500-point marker and 1.4–1.8 ms for the sampled 6,000-point Pencil/crayon paths. These measure JavaScript drawing-call time on this machine, not completed GPU frames, physical Pencil latency, or iOS performance. No rendering-model replacement was justified by that measurement.

Source review found that position-based point filtering also discarded stationary pressure changes. The canvas now updates the last pressure factor when movement is below the sampling threshold, without adding duplicate points. Fine dots can swell and thin as force changes. Zero-pressure lift samples still retain the previous width.

Widths no longer round to a tenth of an art unit at stroke creation or pressure compaction. That rounding could noticeably change a 2-point stroke at high zoom. New drawing, mirrored, and stamp-trail coordinates use hundredths of an art unit. Existing saved strokes remain unchanged.

Synthetic pen inputs in the actual browser canvas verified stationary growth and shrinkage (16 → 34 → 18 canvas pixels in the sampled case), one retained point, stable width on lift, and undo/redo. At 6× zoom with a 2-point brush, coordinates remained `400.03,300.02`, the mirrored point was `399.97,300.02`, and live versus committed dot pixels matched exactly. JavaScript syntax, prior isolated drawing checks, Swift parsing, and whitespace checks passed. Physical Pencil feel still requires device validation. Screenshot: `drawing-fine-pressure.png` in this chat's visualization directory.

### Resize and layout continuity

The web canvas now stays at one structural position in SwiftUI while portrait, landscape, and left-handed controls reflow around it. Previously the conditional stacks could recreate its coordinator and reload the session’s original drawing. Resizing also preserves the art point at the viewport center and its screen scale within zoom limits; a whole-page view remains fitted. Pencil and mouse marks arriving while the resized region map rebuilds join the existing deferred input queue. The zoom sticker now records transitions into zoom rather than every zoom update.

The temporary browser canvas verified resizing from 1000×650 to 600×650 and then 900×450: center and scale, the original stroke, input queued during map rebuilding, and undo/redo survived. Returning to whole-page view kept it fitted on the next resize. Swift typechecking passed. This verifies the embedded canvas; SwiftUI rotation and toolbar hit testing still need an iOS device check.

### Pencil tool-change overhead

Accessibility labels are now initialized once when each web document becomes ready, including after a WebKit reload. Previously every tool, color, or size change called `setAccessibilityText`, rewriting the role and label of every SVG region. Individual fill changes continue to refresh the affected labels. This removes a full-page DOM pass from tool changes without changing the drawing renderer. Swift typechecking and the lightweight JavaScript checks passed. Physical Pencil latency remains unmeasured.

### Feedback during fast Pencil gestures

Stamp trails previously posted a native sound/haptic message for every coalesced input sample that placed a stamp. Bucket sweeps posted one for every newly crossed region, including several regions filled synchronously between two input samples. The native sound player stops its current effect on every new request, while haptics already reject requests less than 60 ms apart.

Continuous stamp and fill gestures now limit their feedback bridge requests to one per 60 ms. Each new gesture responds immediately. Artwork sampling, stamp spacing, fill interpolation, history, replay sounds, and separate tap feedback remain unchanged. No delayed feedback timer is introduced, so a completed gesture cannot leave sound requests queued to fire afterward.

A temporary check using the actual canvas functions delivered 240 movement samples over one second: all 273 expected trail stamps remained, with at most 18 feedback requests. A synchronous burst of 200 fill feedback requests emitted one immediately, resumed at 60 ms, and separate new gestures each emitted immediately. The prior drawing and deferred-input checks and JavaScript syntax checks passed. This verifies message cadence and mark preservation, not physical Pencil latency or the perceived audio rhythm on a device.

### Pencil takeover during animated zoom

Pencil contact during a toolbar or keyboard zoom previously queued ink until the 240 ms animation timer fired. Contact now captures the visible transform, cancels that timer, and starts the region-map handoff immediately at that position. A new pinch and a resize can also take over the visible frame. Saving or committing cancels pending animation timers, preventing an old callback from committing a later gesture.

Pan limits previously treated the margin-expanded viewBox as artwork while using the artwork’s origin. That could push a modest zoom sideways. Limits now use the artwork dimensions and include nonzero SVG origins, relevant to the cupcake, apple, butterfly, and snail pages. Freezing an animation retains its exact visible transform rather than clamping it to another position.

The browser check verified animation cancellation, the queued mark’s position, a stationary lift retaining that position, undo/redo, absence of a stale zoom after its old deadline, and pinch takeover. The handoff still waits for region-map rasterization; this does not claim zero latency. Temporary geometry checks passed centered whole-page and pan-edge constraints in portrait and landscape for both zero-origin and cropped-origin artwork. Prior drawing, feedback, and deferred-input checks passed. Physical Pencil latency remains unverified.

### Fill feedback preserves holes

The spreading-fill animation previously built its clip from only the region’s path data. It omitted the even-odd hole rule. The clip now clones the region geometry, preserves its local transform, and applies its computed fill rule as the clip rule. This keeps live feedback consistent with the final fill.

A browser comparison of the 25 bundled regions declaring even-odd fill found seven shapes whose coverage differs under the default nonzero rule: backpack, pie, stocking, anchor, two compass shapes, and clock. The diagnostic also rendered the actual ripple on a ring with nested contours: the surrounding ink was pink while its hole remained white, with `evenodd` on the live clip. All bundled region elements are currently paths; cloning also avoids assuming path-only geometry for future pages. Existing drawing/deferred-input checks and JavaScript syntax checks passed. Screenshot: `drawing-fill-holes.png` in this chat’s visualization directory.

### Pencil tool switches resume drawing

Pencil double-tap and squeeze actions that switch to the eraser or previous tool now dismiss an open palette or size picker. Previously the selected tool changed while the controls remained open, leaving the canvas in dismissal mode; the next contact only dismissed the controls. Palette and ink-attribute actions keep their existing toggle behavior. Existing contacts used to dismiss controls still stay ignored until lift.

Source review confirms both switching actions use the existing overlay dismissal path. Swift typechecking passed. Physical Pencil double-tap/squeeze interaction remains part of the device check before release.

### Automatic previews yield to resumed input

A state message can request a gallery preview shortly before the next Pencil contact. The native preview path now asks the canvas whether it is still idle before hiding guides or starting a WKWebView capture. Active strokes, pending taps, pinches, zoom animations, map rebuilding, buffered marks, replay, magic-fill animation, and a zoomed view defer the request. One 500 ms persistence retry is scheduled, and zoomed views retain the existing retry-on-zoom-out behavior. Explicit Photos captures keep their existing settled, blocked-input path.

A skipped check decrements the native in-flight count and can finish a pending close. Its render generation is checked before starting guide suppression, so a response from a replaced document cannot start a capture in the new one. This narrows the request-to-capture race; a contact can still arrive after the readiness response, and a snapshot already in progress is not cancelled.

Temporary source-function checks passed each busy condition, immediate idle acceptance, replacement of the retry timer instead of accumulating timers, and the retry reaching persistence after idle. JavaScript syntax and diff checks passed. Native WKWebView scheduling and physical Pencil latency still require device validation.

### Done recognizes queued first marks

The history bridge counted a queued Pencil down for Undo availability but omitted it from `hasArt`, which controls Done. A first mark waiting for a zoom map therefore still appeared blank to the native toolbar. Pending meaningful artwork now contributes to both values. A queued eraser contact on an untouched page contributes to neither, preserving the blank-eraser behavior.

Temporary checks of the actual history function passed queued first-mark availability, a blank queued eraser remaining empty, erasing existing art, command-only queues, active-stroke Redo suppression, and cancellation restoring availability. JavaScript syntax and diff checks passed. The existing snapshot preparation still drains queued input and settles it before Photos capture; no save format changed.

### Outline colors respect the input timeline

User-requested outline-color changes now join the deferred command queue and settle a live stroke before recording the color action. Previously a color change during a map rebuild could enter undo history before an earlier queued mark; changing lines during a live stroke could produce the same reversal. Undo/redo restoration and initial-state loading remain immediate and do not create new user actions.

Temporary checks using the actual line-color, queue, Undo, and Redo functions passed: a live stroke precedes its color change; queued input precedes two successive line colors; undo restores those colors in reverse order before removing the stroke; redo restores a color; and restoration bypasses the user-command queue. JavaScript syntax and whitespace checks passed. No test files were added to the project.

### Replay preparation is cancellable

Replay previously marked itself active only after asynchronous whole-page preparation. A stop, tap, Undo, background flush, or later request could therefore be overtaken by an older preparation callback. That callback could also settle a newer Pencil stroke after the map finished rebuilding.

Replay now reserves its request token and reports its preparing state immediately, exposing Stop and suppressing duplicate requests. Preparation checks cancellation before settling buffered input; playback checks again before clearing the page. Ending preparation leaves the live layer alone, while ending active playback restores the completed picture. Hover, color pickup, accessibility fill activation, zoom-in commands, missing-part hints, and automatic previews recognize the preparing state. A replay requested during the first live or queued mark can settle that artwork; if preparation ends with no artwork, the reported playback state resets.

Temporary checks using the actual replay/preparation functions passed duplicate suppression, immediate playback-state reporting, Stop before map completion, preservation of a newer live stroke, isolation of old versus newer requests, and clearing the playback state when preparation leaves an empty picture. Existing drawing, deferred-input, and preview-readiness checks passed. JavaScript syntax and Swift source parsing passed. No simulator or full build was needed for this embedded-script change; physical Pencil and native Stop-button timing remain unverified.

### Spray geometry survives zoom

The spray brush previously recomputed its minimum speck radius from the current `unitsPerPoint` on every render. Zooming could change an existing stroke’s texture. Its bounds also assumed a fixed fraction of brush width, omitting the larger minimum specks used by fine brushes.

New spray strokes retain their creation-time radius as the optional `d` field. Parsing preserves a valid radius within the brush’s supported range. Older strokes acquire a radius at their first render after layout, using the whole-page fit and a brush-relative cap; their original creation zoom was not recorded and cannot be recovered exactly. The retained radius then survives zoom, replay, mirroring, save, and reopening. Bounds include the spray reach plus the largest randomized speck radius.

Temporary checks of the actual rendering geometry covered 240 dot/trail cases across 2-, 6-, 22-, and 46-point widths. Art-space speck geometry stayed identical after zoom changes and serialization/parsing, and every speck fit the updated bounds. The sample included 260 fine specks beyond the old bounds. Legacy radius initialization was also checked. These are geometry checks, not pixel-render or physical Pencil latency measurements. JavaScript syntax, Swift source parsing, existing drawing checks, and diff checks passed.

### Rendered fine-spray follow-up

The full embedded canvas was exercised in the temporary browser preview at 6× zoom using a stroke created with the 2-point brush at whole-page fit. In the final measured sample, 15,576 visible live pixels stayed inside the corrected bounds; 1,446 would have exceeded the previous bounds. Cancelling left zero live pixels and Undo cleared the paint layer.

The first Undo/Redo comparison differed at antialiased edges despite identical speck geometry, seed, alpha, composite operation, and transform. It affected 733 alpha pixels, with a maximum alpha difference of 110/255 and a total-alpha difference of 2,744 across approximately 3.88 million summed alpha units. The readback-heavy browser diagnostic may switch rasterization behavior; this is an inference, not proof of the cause. After one redraw, subsequent Undo/Redo and serialization/reopening matched exactly in every RGBA channel. No production canvas settings were changed to force a diagnostic result. A native WebKit spray redraw check remains open before release. Screenshot: `drawing-spray-pixels.png` in this chat’s visualization directory.

## Code audit (3 November 2026)

Read-only review of the Swift sources outside the drawing canvas, from the code only. Nothing was compiled or run (no Swift toolchain was available), so the edits below are **untested**: typecheck and run them in Xcode before release.

- Localization: four strings chosen with a ternary of string literals (`BreakTimeView`, `CelebrationView`, `StickerBookView`) took SwiftUI's verbatim initializer, so their existing translations never showed. They now pick between `Text` values.
- New tab: `newPages` could list a page that belongs to two groups twice (`heartspattern`), giving `ForEach` duplicate ids. It is deduplicated, and the started-page check is one set lookup instead of a scan per page.
- Library: `ColoringPage.pageOfTheDay()` scored every page on each call, and each visible tile called it. The last answer is kept, keyed by day, calendar and hidden pages.
- Grown-ups area: the favorite-color scan read and parsed every drawing on the main thread; it now runs in the background (`ArtworkStore.allFillPaints`) and breaks ties deterministically. Restoring a backup reads and validates the file in the background and disables the button meanwhile.
- Find a Picture, Print a Page, Choose Pictures, Share Pictures, Siri's picture query and the page gallery computed the same lists several times per redraw or per row; each is computed once now. The gallery's per-card `firstIndex` scan and per-card formatter are gone.
- Art Show: the three copies of the keep-awake/music code share one helper.
- `NamePage` no longer force-casts a font attribute without checking its type.
- `public/privacy.html` now says where the artist's name appears (Art Show, picture book, certificates, My Name) and mentions backups and printing. Its date is updated; republish the page.

Not changed, for the owner to decide:
- ~~`AppInfo.privacyPolicyURL` is still `nil`.~~ Done 29 November 2026: the pages are hosted at https://sudoswisshub.github.io/mo-the-painter/ and linked from the grown-ups area.
- The support address in the app and on the public pages is a personal Gmail address (`AppInfo.supportEmail`).
- The grown-ups question has no lockout after repeated wrong answers (it only picks a new question). A cooldown needs new translated strings.

## Release preparation (29 November 2026)

Built and tested in Xcode 27.2 on the iPhone 17 Pro Max simulator, with the uncommitted rename to Mo the Painter and the 35 new pages included.

- Build: app and Fridge Door widget build with no warnings in the app's own code. The one warning, in `DailyColor.swift` (main-actor `reduceMotion` read in a keyframe closure), is fixed.
- Tests: 15/15 Xcode unit tests and 12/12 canvas tests pass.
- Siri phrases: Xcode 27 rewrote `AppShortcuts.xcstrings` into phrase sets, keeping only the first phrase of each translation and marking it for review. The second phrases' translations, still in stale entries, were merged back in and the stale entries removed. `check_localizations.py` now understands phrase sets.
- Strings: "Picture is back!", the Keep Coloring Siri description and "Open-Source Licenses" were missing in all eight languages and are now translated (without a native speaker). Names and bare placeholders are marked not to translate.
- Siri name: the Home Screen name is "Mo"; `INAlternativeAppNames` adds "Mo the Painter" so either works in phrases.
- Dependencies: MijickPopups was linked but never imported and has been removed. Lottie and SimpleToast are Apache 2.0; their notices and the license text are in the grown-ups area (Open-Source Licenses) and on the terms page.
- Public pages: `privacy.html`, `support.html` and `terms.html` are rewritten for Mo the Painter and 1.6, with the support address unchanged.

Second pass (30 November 2026, simulator):
- Release archive: `xcodebuild archive` (Release, generic iOS device) succeeds, signed with the development certificate. The archive holds version 1.6 (7) in the app and the widget, the camera, microphone and Photos texts, the Siri alternative name, the privacy manifest, all nine languages, the App Group and Group Activities entitlements, and the embedded widget. Upload it from Xcode's Organizer, which re-signs for the App Store. No distribution export was done from here, and nothing was uploaded.
- Bug fixed: the celebration card after Done was pushed about 40 points right (its right-hand buttons cut off) by the fixed 520 point sparkle burst. Fixed in `CelebrationView.swift` and checked on an iPhone 17 Pro Max and an iPad Pro 13-inch.
- Privacy manifest: `ArtworkStore` reads file modification dates in the app's own folder, so `NSPrivacyAccessedAPICategoryFileTimestamp` (reason `C617.1`) is now declared next to UserDefaults. Apple flags undeclared uses of these APIs at upload.
- Seen working in the simulator: Surprise me, fill, undo state, Done saving to Photos, the celebration and stickers, the streak badge, the Sticker Book with progress bars, Search, My Art, Color World with finished pictures,, the new layout on iPad, and Picture Puzzle (touch and hold a finished picture in My Art > Make a puzzle; the 4, 9 and 16 piece choices, ghost guide, tray and shuffle show; a dragged piece snapped into its place, and a piece dropped in the wrong place returned to the tray). Sounds are now off by default, so none were heard.
- App Store submission text and 11 real screenshots are in `AppStore/`.

Still open for the owner:
- Add the privacy policy URL (https://sudoswisshub.github.io/mo-the-painter/privacy.html) and support URL (https://sudoswisshub.github.io/mo-the-painter/support.html) in App Store Connect. The pages are live and the app links to them.
- Change the App Store name, subtitle, keywords and screenshots to Mo the Painter. The app icon has no text, so it needs no change.
- Everything in the device checklist below. The simulator has no camera, microphone, FaceTime or Home Screen widget, so Color Catcher, Talking Pictures, Scan My Drawing, Color Together and the Fridge Door widget are still unseen.

## Before uploading

0. Run `node --test Tests/Canvas/canvas.test.mjs` (newer Node no longer accepts the folder) and the Xcode unit tests (see above). Both passed on 29 November 2026.
1. Make one release archive on a suitable machine. Typechecking does not run asset compilation, App Intents metadata extraction, linking, signing, or archive validation. Confirm build 7 is unused in App Store Connect.
2. On an iPhone and iPad, briefly use bucket fill, brush, stamps, undo, Done with Photos permission allowed and denied, and reopen a drawing. Check the mixer in landscape and with larger text. With Apple Pencil, check light/firm pressure, slow fine marks, fast stamp trails, contact during zoom, resting-hand rejection, and rotation while zoomed in.
3. Try a backup round trip and Recently Deleted, including deletion while another iPad window has the drawing open. Check name drawings after changing the artist name.
4. Check printing, Siri phrases, VoiceOver, the Art Show after backgrounding, and listen to the new tunes. These behaviors remain unverified on a device.

5. The seven new features were written without a compiler (Linux sandbox) and have never run. Build first, then on a device:
   - **Picture Puzzle**: page gallery › puzzle button on a finished drawing; 4/9/16 pieces in portrait and landscape, iPhone and iPad; VoiceOver can place pieces.
   - **Color World**: My Art › Color World with 0, 1 and 30+ finished drawings; a drawing with a colored-in background shows framed; tap reactions; evening look; Reduce Motion holds still.
   - **Color Catcher** (turn on in grown-ups): camera permission allowed and denied; the aiming color follows the camera; rotation on iPad; caught color lands in recent colors.
   - **Talking Pictures** (turn on in grown-ups): microphone allowed and denied; record, listen, keep, delete; Art Show waits for the recording; background music and sounds still play afterwards (the audio session goes back to ambient); backup round trip keeps recordings.
   - **Fridge Door widget**: the App Group must be enabled for both App IDs; add small/medium/large widgets, finish a picture and see it appear; StandBy on iPhone; tinted Home Screen keeps colors.
   - **Color Together** (turn on in grown-ups; needs Group Activities on the App ID and two devices on FaceTime): start from the coloring screen, the other device opens the page, fills, undo and magic fill sync both ways, a late joiner catches up, leaving the screen ends the session.
   - **Scan My Drawing**: scan a marker drawing and a pencil drawing, a photo taken in uneven light, and a photo with no drawing (should say so); color the result, use color by number on it, back up and restore it.

## Engineering follow-up (31 October 2026)

- The canvas script and stylesheet now live in `ColorBuddySwift/Canvas/` and are loaded by `CanvasResources`. `node --test Tests/Canvas/` runs 12 tests against the real `canvas.js` with a stub DOM (colors, stamp sequences, saved-stroke validation, save/reopen, geometry). They do not cover WebKit rendering or Pencil input.
- New `ColorBuddySwiftTests` unit-test target (shared `ColorBuddySwift` scheme) with `ArtworkStore` tests for saving, deletion, Recently Deleted, recovery from interrupted moves, previews and backups. These have been typechecked but **not yet run**; run them once with Product › Test in Xcode, or:
  `xcodebuild test -project ColorBuddySwift.xcodeproj -scheme ColorBuddySwift -destination 'platform=iOS Simulator,name=CM Check'`
- Recently Deleted is now interruption-safe: the drawing's state file decides where it lives, each index lists a drawing before its files move, and launch repairs a half-finished move (orphaned trash files are listed again with a full 30 days, stale entries dropped, a drawing in both folders keeps its library copy, a left-behind preview follows its drawing). Delete removes files before rewriting the index. Individual writes are still best-effort; a full disk shows the existing retry prompt.
- Previews are read on the store's background queue after launch rather than on the main thread. They are still held in memory once loaded.
- `python3 Tools/check_localizations.py ColorBuddySwift/*.xcstrings` checks for missing translations, unreviewed states and placeholder mismatches; all catalogs pass. Strings identical to English were reviewed (all are shared words such as Pizza or Panda). Fluency still needs native speakers.
- `project.yml` now sets the Info.plist version keys, so `xcodegen generate` no longer resets them to 1.0 (1). The Xcode project is generated from it.
- Large views were split by moving whole types into their own files (palette, menus, settings, grown-up sub-screens, sticker data, certificates, daily color); no behavior changed.

## Apple rules check (2 December 2026)

Checked App Store Connect with `asc`, the code and bundle, the public pages, the store assets, and Apple's App Review Guidelines (page dated 16 October 2026) and help pages. 55/55 unit tests and 15/15 canvas tests pass; a Release archive of 1.0 (9) succeeds (`build/Mo-1.0-9.xcarchive`, development-signed).

Fixed:
- The monthly plan had a 3-day trial in App Store Connect, against the listing, Terms, Support and `Mo.storekit`. Its 175 territory offers were removed (list kept in `build/monthly-trial-offers-removed-2026-12-02.json`); the yearly trial is unchanged.
- Both subscriptions' review screenshot showed that monthly trial; replaced.
- App Review notes were empty; added from `AppStore/LISTING.md`, now describing the Santa Edition, widget and Siri shortcuts (guideline 2.3.1). The contact was already filled in.
- The Fridge Door widget lacked 10 of the 18 translations; added, without native review.
- Apple's screenshot specifications require a medium Dynamic Island iPhone size; made in `AppStore/<folder>/framed/iPhone-6.3/` (not uploaded).
- `ThirdPartySVG/README.md` implied more pages came from Openclipart than do.

Still blocking submission:
- Upload the `iPhone-6.3` screenshots: 4 for each of the 20 store languages (76 files; Spanish serves two).
- Upload build 9 and attach it to version 1.0 (only build 8 is in App Store Connect). `build/Mo-1.0-9.ipa` is exported with cloud-managed distribution signing and App Store profiles for the app and widget; not uploaded.
- Submit both subscriptions and their group together with version 1.0. The draft review submission that held them disappeared during this check. No command here deletes submissions; whether it was removed in the web interface or dropped when the offers changed is unknown. There is none now.

Not verifiable from here:
- App Privacy published as Data Not Collected; EU trader status; China mainland ICP filing number (required by Apple for some apps; the app is set to sell there).
- Camera, microphone, FaceTime and the Home Screen widget on a real device (guideline 2.1 asks for on-device testing).

Judgement risk: after the fifth new picture, saved pictures cannot be colored until Monday. It is disclosed in the app and listing, but a reviewer could object.
