# Fix: Scroll to Bottom When Loading Historical Chat Messages

## Problem

When the user taps a recent chat session in the side drawer, the historical
messages load correctly but the scroll position stops somewhere in the middle
instead of scrolling to the very bottom (the last message).

This is especially noticeable with long conversations — short chats sometimes
work by coincidence, but long chats consistently stop mid-list.

## Root Cause

`SliverList.builder` lazily builds children and uses a **default estimated
item extent** for items that haven't been laid out yet. `maxScrollExtent` is
computed from these estimates, not from actual layout. The estimate drifts
further from reality as the list grows longer.

When `_scrollToBottom()` reads `maxScrollExtent` and animates to it, the
value reflects only the estimated extent — not the true extent after all
items are built and laid out.

### Why simple fixes don't work

| Approach | Why it fails |
|---|---|
| Single `animateTo(maxScrollExtent)` | Extent is an estimate for unbuilt items. |
| Double post-frame callback | Only corrects one level of drift; long chats need more. |
| `Scrollable.ensureVisible` on a bottom anchor | The anchor is already in the viewport, so it never forces the sliver to build unbuilt items above it. |
| Single `jumpTo` + post-frame `animateTo` | Each jump only builds items visible at the *current* estimated extent. After layout, the extent grows — but the new extent is still an estimate for the *remaining* unbuilt items. |

## Solution — Iterative Jump-to-Bottom

The final approach iteratively jumps to `maxScrollExtent` until it stops
growing, then animates to the stabilized extent:

```dart
/// Maximum number of iterative jumps before giving up.
static const int _maxScrollIterations = 50;

void _scrollToBottom() {
  // Defer to the next frame so we never call jumpTo during build.
  WidgetsBinding.instance.addPostFrameCallback((_) {
    _scrollToBottomIterative(iteration: 0);
  });
}

void _scrollToBottomIterative({required int iteration}) {
  if (!_scrollController.hasClients) return;
  if (iteration >= _maxScrollIterations) return;

  final position = _scrollController.position;
  final currentExtent = position.maxScrollExtent;

  if (currentExtent <= 0) return;

  // Jump to the current estimated max extent to force more items to build.
  position.jumpTo(currentExtent);

  // After layout, check if the extent grew. If it did, iterate again.
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!_scrollController.hasClients) return;

    final newExtent = _scrollController.position.maxScrollExtent;
    if (newExtent > currentExtent) {
      // More items were built — extent grew. Keep going.
      _scrollToBottomIterative(iteration: iteration + 1);
    } else {
      // Extent stabilized — animate to the true bottom.
      _scrollController.animateTo(
        newExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  });
}
```

### How it works

1. **Defer to next frame** — never call `jumpTo` during the build phase.
2. **Jump to current `maxScrollExtent`** — forces the sliver to build and lay
   out items that would be visible at that estimated position.
3. **Post-frame: compare extents** — after layout, check if `maxScrollExtent`
   grew (meaning more items were built with real heights).
4. **If extent grew → iterate** — the new extent is still an estimate for
   remaining unbuilt items, so jump again.
5. **If extent stabilized → animate** — the true bottom has been reached;
   smoothly animate to it.

Each iteration peels away one layer of estimation error. The loop converges
to the true bottom regardless of conversation length. A safety cap of 50
iterations prevents infinite loops (far more than any realistic chat would
ever need).

### Why this is safe for all scroll triggers

`_scrollToBottom()` is called from the `BlocConsumer` listener whenever
messages change — new messages, streaming chunks, typing indicator, and
historical message loads. The iterative approach works correctly for all
cases:

- **New message / streaming chunk**: extent grows by one item → one iteration,
  then animate. Feels instant.
- **Historical load**: extent grows by many items → multiple iterations,
  then animate. Converges to true bottom.
- **User scrolled up**: the method still fires but the user can keep scrolling
  freely — it doesn't lock the scroll position.

## Files Changed

- `lib/presentation/screens/ai_assistant/ai_assistant_screen.dart`
  — Replaced `_scrollToBottom()` with iterative `jumpTo` + post-frame
  approach. Added `_maxScrollIterations` constant and
  `_scrollToBottomIterative()` helper.

## Verification

1. Open the app and log in.
2. Open the side drawer and tap a recent chat session with **many** messages
   (long conversation).
3. Confirm the chat scrolls all the way to the bottom (last message visible).
4. Repeat with a short conversation — confirm it also scrolls to the bottom.
5. Send a new message — confirm auto-scroll still works for new messages.
6. While a bot reply is streaming, confirm the view stays at the bottom.
7. Manually scroll up during a conversation — confirm the user can scroll
   freely without being forced back to the bottom.
8. Confirm no regression: typing indicator, voice recording, and all other
   chat features work as before.