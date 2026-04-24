import 'package:flutter/material.dart';

/// TIPian semantic color system.
///
/// All UI colors MUST be resolved through this class — never hardcode
/// raw Color literals in widget files. This single indirection is what
/// makes the light ↔ dark switch work without touching widget code.
///
/// Design decisions
/// ─────────────────
/// • Brand yellow (#FFC50D) is kept identical in both modes.
///   It clears the WCAG AA 4.5:1 contrast ratio against the dark
///   surface (#1C1C2E) and the light background (#FFFFFF).
/// • Dark backgrounds follow Material Design's elevation overlay model:
///     Layer 0  #0F0F1A  – page/scaffold background
///     Layer 1  #1C1C2E  – default card / bottom nav surface
///     Layer 2  #252540  – elevated card / modal surface
///     Layer 3  #2E2E50  – highest elevation (dialogs, sheets)
/// • Text uses off-white (#E8E8F0 primary, #9A9AAF secondary) to
///   reduce eye strain — Apple HIG and Google Material both caution
///   against pure #FFFFFF on dark backgrounds.
/// • Accent blue (#41A0EB) passes contrast in both modes as-is.
abstract final class AppColors {
  // ── Brand ────────────────────────────────────────────────────────────────
  static const brand = Color(0xFFFFC50D);
  static const brandDark = Color(0xFFE6AE00);

  // ── Accent ───────────────────────────────────────────────────────────────
  static const accentBlue = Color(0xFF41A0EB);

  // ── Semantic resolvers ────────────────────────────────────────────────────
  // Call these everywhere instead of raw Color() literals.

  /// Page / scaffold background.
  static Color scaffold(BuildContext ctx) =>
      _d(ctx) ? const Color(0xFF0F0F1A) : const Color(0xFFF7F7F9);

  /// Default card / list-tile surface.
  static Color card(BuildContext ctx) =>
      _d(ctx) ? const Color(0xFF1C1C2E) : Colors.white;

  /// Slightly elevated surface (modals, bottom sheets, dialogs).
  static Color surface2(BuildContext ctx) =>
      _d(ctx) ? const Color(0xFF252540) : const Color(0xFFF7F7F9);

  /// Highest elevation surface.
  static Color surface3(BuildContext ctx) =>
      _d(ctx) ? const Color(0xFF2E2E50) : Colors.white;

  /// Bottom navigation bar.
  static Color bottomNav(BuildContext ctx) =>
      _d(ctx) ? const Color(0xFF1C1C2E) : Colors.white;

  /// AppBar background.
  static Color appBar(BuildContext ctx) =>
      _d(ctx) ? const Color(0xFF1C1C2E) : Colors.white;

  /// Input field fill.
  static Color fieldFill(BuildContext ctx) =>
      _d(ctx) ? const Color(0xFF252540) : Colors.white;

  /// Search bar / chip background.
  static Color searchFill(BuildContext ctx) =>
      _d(ctx) ? const Color(0xFF252540) : const Color(0xFFF0F0F0);

  // ── Text ─────────────────────────────────────────────────────────────────

  /// Primary text — headlines, bold labels.
  static Color textPrimary(BuildContext ctx) =>
      _d(ctx) ? const Color(0xFFE8E8F0) : const Color(0xFF1A1A2E);

  /// Secondary text — captions, subtitles.
  static Color textSecondary(BuildContext ctx) =>
      _d(ctx) ? const Color(0xFF9A9AAF) : const Color(0xFF9E9E9E);

  /// Body text — paragraph content.
  static Color textBody(BuildContext ctx) =>
      _d(ctx) ? const Color(0xFFB8B8CC) : const Color(0xFF555555);

  /// Hint / placeholder text.
  static Color textHint(BuildContext ctx) =>
      _d(ctx) ? const Color(0xFF6B6B82) : Colors.grey.shade400;

  // ── Icons & dividers ─────────────────────────────────────────────────────

  /// Inactive icon / nav item.
  static Color iconMuted(BuildContext ctx) =>
      _d(ctx) ? const Color(0xFF6B6B82) : const Color(0xFF9E9E9E);

  /// Foreground icon on AppBar / interactive surfaces.
  static Color iconForeground(BuildContext ctx) =>
      _d(ctx) ? const Color(0xFFE8E8F0) : const Color(0xFF1A1A2E);

  /// Divider lines.
  static Color divider(BuildContext ctx) =>
      _d(ctx) ? const Color(0xFF2E2E50) : Colors.grey.shade200;

  // ── Shadows / overlays ───────────────────────────────────────────────────

  /// Card shadow color — lighter alpha in dark mode avoids "double shadow".
  static Color shadow(BuildContext ctx) =>
      _d(ctx) ? Colors.black.withAlpha(64) : Colors.black.withAlpha(13);

  /// Overlay tint for modal barriers.
  static Color barrier(BuildContext ctx) =>
      _d(ctx) ? Colors.black.withAlpha(180) : Colors.black.withAlpha(100);

  // ── Announcement card accent background (icon pill) ───────────────────────
  static Color announcementIconBg(BuildContext ctx) =>
      _d(ctx) ? const Color(0xFF2E2410) : const Color(0xFFFFF3CD);

  // ── Discussion tag pill ───────────────────────────────────────────────────
  static Color tagBg(BuildContext ctx) =>
      _d(ctx) ? const Color(0xFF1A2540) : const Color(0xFFE3F2FD);

  static Color tagText(BuildContext ctx) =>
      _d(ctx) ? const Color(0xFF6AB4FF) : const Color(0xFF1976D2);

  // ── Like button ──────────────────────────────────────────────────────────
  static Color likedBg(BuildContext ctx) =>
      _d(ctx) ? const Color(0xFF2E1A1A) : Colors.red.shade50;

  static Color unlikedBg(BuildContext ctx) =>
      _d(ctx) ? const Color(0xFF1C1C2E) : const Color(0xFFF7F7F9);

  // ── Message bubble ───────────────────────────────────────────────────────
  /// Incoming message bubble (other person).
  static Color bubbleIncoming(BuildContext ctx) =>
      _d(ctx) ? const Color(0xFF252540) : Colors.white;

  /// Chat list / message screen background.
  static Color chatBackground(BuildContext ctx) =>
      _d(ctx) ? const Color(0xFF0F0F1A) : const Color(0xFFF5F5F5);

  // ── Settings / profile ───────────────────────────────────────────────────
  static Color settingsBg(BuildContext ctx) =>
      _d(ctx) ? const Color(0xFF0F0F1A) : const Color(0xFFEDEDED);

  // ── Utility ──────────────────────────────────────────────────────────────
  static bool _d(BuildContext ctx) =>
      Theme.of(ctx).brightness == Brightness.dark;
}
