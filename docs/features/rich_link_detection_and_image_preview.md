# Feature: Rich Link Detection & Image Preview in AI Assistant Chat

## Date

2026-09-08

## Overview

When the AI assistant streams decrypted text chunks, some chunks contain URLs (links to images, documents, videos, etc.). Currently these links appear as plain text in the chat bubble. This feature implements:

1. **Link Detection & Styling** — Automatically detect URLs in the bot's decrypted text chunks and render them as bold, styled links within the chat bubble.
2. **Clickable Links** — Make detected links tappable. Tapping a link opens it via the system browser (`url_launcher`) by default.
3. **Image Preview Dialog** — When a link points to an image file (extensions: `.jpg`, `.jpeg`, `.png`, `.gif`, `.webp`, `.bmp`, `.svg`), tapping it opens a full-screen modal dialog that displays the image inline, with a close (✕) button in the top-right corner. The dialog is responsive and uses the app's existing theme, colors, and fonts for consistency.

## Current Behavior

The decrypted chunk text arrives as raw strings like:

```
Decrypted chunk: You can view an overview of our CRM capabilities and its application across different stages of the sales process at the following link:

https://ne-at-Different-Stages-of-the-Sales-Process-1.jpg

Please let me know if you need any additional details...
```

The `ChatMessageBubble` widget renders this as a single `Text` widget with no special handling for URLs.

## Desired Behavior

1. URLs in the bot message text are detected and rendered with **bold** styling and the app's link color (`AppColors.link` = `#E56000`).
2. Tapping a link:
   - **Image links** (`.jpg`, `.jpeg`, `.png`, `.gif`, `.webp`, `.bmp`, `.svg`): Opens the **Image Preview Dialog**.
   - **Document links** (`.pdf`, `.doc`, `.docx`, `.xls`, `.xlsx`, `.txt`, `.csv`): Opens in the system browser (or can be extended later for in-app preview).
   - **Video links** (YouTube, Vimeo, `.mp4`, `.avi`, `.mov`, `.webm`): Opens in the system browser.
   - **Other links**: Opens in the system browser.
3. The **Image Preview Dialog**:
   - Full-screen modal with semi-transparent dark backdrop.
   - Close (✕) button in the top-right corner.
   - Image displayed centered, fitting within screen bounds with proper aspect ratio.
   - Uses `AppColors`, `AppTextStyles`, `AppConstants`, and `ResponsiveHelper` for consistent theming.
   - Loading indicator while the image loads.
   - Error state if the image fails to load.

## Architecture

This feature follows the existing Clean Architecture + BLoC pattern used throughout the app.

### Layers

| Layer | Component | Description |
|-------|-----------|-------------|
| **Utility** | `LinkDetector` | Static utility that parses text and extracts URLs with their positions. Determines the link category (image, document, video, other). |
| **Widget** | `RichChatText` | New widget that replaces the plain `Text` widget in `ChatMessageBubble`. Uses `RichText` with `TextSpan` children to render normal text and bold/colored link spans. |
| **Widget** | `ImagePreviewDialog` | New modal dialog widget for displaying image links inline. Follows the same pattern as `OtpVerificationDialog` and `AccountNotFoundDialog`. |
| **Screen** | `AiAssistantScreen` | No changes needed — the link handling is encapsulated in the bubble widget. |
| **BLoC** | `AiAssistantBloc` | No changes needed — link detection is purely a UI concern. |

### File Changes

| File | Action | Description |
|------|--------|-------------|
| `lib/core/utils/helpers/link_detector.dart` | **Create** | URL detection, extraction, and categorization utility. |
| `lib/presentation/widgets/chat/rich_chat_text.dart` | **Create** | `RichText`-based widget that renders text with clickable, styled links. |
| `lib/presentation/widgets/dialogs/image_preview_dialog.dart` | **Create** | Full-screen modal dialog for image preview with close button. |
| `lib/presentation/widgets/chat/chat_message_bubble.dart` | **Edit** | Replace plain `Text` with `RichChatText` for bot messages. |
| `pubspec.yaml` | **Edit** | Add `url_launcher` dependency for opening non-image links. |

## Todo Tasks

### Task 1: Add `url_launcher` Dependency

- **File:** `pubspec.yaml`
- **Action:** Add `url_launcher: ^6.3.0` to dependencies.
- **Command:** Run `flutter pub get` after adding.
- **Validation:** `flutter pub get` succeeds without errors.

### Task 2: Create `LinkDetector` Utility

- **File:** `lib/core/utils/helpers/link_detector.dart`
- **Action:** Create a utility class with:
  - A regex pattern to detect URLs in text (supports `http://`, `https://`, and bare `www.` links).
  - An enum `LinkCategory` with values: `image`, `document`, `video`, `web`.
  - A method `detectLinks(String text)` that returns a list of `DetectedLink` objects, each containing:
    - `url` (String) — the full URL.
    - `startIndex` (int) — position in the original text.
    - `endIndex` (int) — end position in the original text.
    - `category` (LinkCategory) — determined by file extension or domain.
  - Image extensions: `.jpg`, `.jpeg`, `.png`, `.gif`, `.webp`, `.bmp`, `.svg`.
  - Document extensions: `.pdf`, `.doc`, `.docx`, `.xls`, `.xlsx`, `.ppt`, `.pptx`, `.txt`, `.csv`.
  - Video extensions: `.mp4`, `.avi`, `.mov`, `.webm`, `.mkv`, `.flv`, `.wmv`.
  - Video domains: `youtube.com`, `youtu.be`, `vimeo.com`.
- **Validation:** Unit-testable pure Dart logic.

### Task 3: Create `RichChatText` Widget

- **File:** `lib/presentation/widgets/chat/rich_chat_text.dart`
- **Action:** Create a `StatelessWidget` that:
  - Takes `String text`, `bool isFromUser`, and `ValueChanged<String>? onLinkTap` as parameters.
  - Uses `LinkDetector.detectLinks(text)` to find all URLs.
  - Builds a `RichText` widget with `TextSpan` children:
    - Normal text spans use the existing text style (from `ChatMessageBubble`).
    - Link spans use **bold** weight + `AppColors.link` color (or `AppColors.surface` if `isFromUser` is true, for contrast on the orange bubble).
  - Each link span has a `TapGestureRecognizer` that calls `onLinkTap` with the URL.
  - Handles edge cases: text with no links, text that is entirely a link, multiple links.
- **Validation:** Links appear bold and colored. Non-link text renders normally.

### Task 4: Create `ImagePreviewDialog` Widget

- **File:** `lib/presentation/widgets/dialogs/image_preview_dialog.dart`
- **Action:** Create a `StatelessWidget` dialog following the existing dialog patterns (`OtpVerificationDialog`, `AccountNotFoundDialog`):
  - Takes `String imageUrl` as a required parameter.
  - Static `show(BuildContext context, {required String imageUrl})` method using `showDialog`.
  - Full-screen dialog with `barrierColor: Colors.black87` for semi-transparent backdrop.
  - **Close button:** Positioned at top-right using a `Stack`. An `IconButton` with `Icons.close` (✕), colored `AppColors.surface` (white), with a circular semi-transparent dark background.
  - **Image display:** `Image.network(imageUrl)` wrapped in `InteractiveViewer` for pinch-to-zoom. Shows a `CircularProgressIndicator` (colored `AppColors.primary`) while loading.
  - **Error state:** If the image fails to load, show an error icon + "Failed to load image" text using `AppTextStyles.bodyMedium`.
  - **Responsive:** Dialog `insetPadding` uses `AppConstants.horizontalPadding`. Image constrained to screen width/height with proper aspect ratio (`BoxFit.contain`).
  - **Theming:** Uses `AppColors.surface` for icon colors, `AppColors.primary` for loading spinner, `AppTextStyles` for error text, `AppConstants.defaultRadius` for rounded corners.
- **Validation:** Dialog opens on image link tap, image loads, close button works, pinch-to-zoom works.

### Task 5: Update `ChatMessageBubble` to Use `RichChatText`

- **File:** `lib/presentation/widgets/chat/chat_message_bubble.dart`
- **Action:**
  - Replace the plain `Text(message.text, ...)` widget with `RichChatText`.
  - Pass `isFromUser: message.isFromUser`.
  - Implement `onLinkTap` callback:
    - Use `LinkDetector` to categorize the URL.
    - If `LinkCategory.image` → call `ImagePreviewDialog.show(context, imageUrl: url)`.
    - Otherwise → use `url_launcher` to open the URL externally.
  - Only apply `RichChatText` for **bot messages** (non-user). User messages can keep the plain `Text` widget since users don't send links with special formatting.
- **Validation:** Bot messages with links show styled, clickable links. Image links open the preview dialog. Other links open in the browser.

### Task 6: Integration Testing

- **Action:**
  - Run the app and send a message that triggers a bot response containing a link.
  - Verify the link appears bold and in the link color.
  - Tap an image link → verify the image preview dialog opens with the image displayed.
  - Tap the close button → verify the dialog closes.
  - Tap a non-image link → verify it opens in the system browser.
  - Test on different screen sizes (small, medium, large phones).
- **Validation:** All scenarios work as expected.

## Dependencies

- `url_launcher: ^6.3.0` — new dependency for opening external URLs.

## Notes

- The `LinkDetector` is a pure utility with no Flutter dependencies, making it easy to unit test.
- The `RichChatText` widget is designed to be reusable — it can be used anywhere rich text with links is needed.
- The `ImagePreviewDialog` follows the exact same patterns as existing dialogs (`OtpVerificationDialog`, `AccountNotFoundDialog`) for consistency.
- No changes to the BLoC layer are needed — link detection and rendering is purely a presentation concern.
- The `url_launcher` package is the standard Flutter way to open external URLs and is widely used in production apps.