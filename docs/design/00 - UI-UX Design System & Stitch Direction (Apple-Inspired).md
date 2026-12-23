# 1. Visual Philosophy: Calm Precision (Apple HIG for POS)

AegisTill handles complex, high-stakes edge payment recovery (WAL, monotonic FSMs, ISO-8583 reversals), but the cashier interface must feel effortlessly calm, fast, and unmistakable—like an Apple Retail Store iPad POS or modern iPadOS utility.

- **Clarity Over Telemetry:** Technical mechanics (attestation, WAL scans, clock sync, MAC addresses) stay invisible during normal operations. Collapse them into a single clean status pill ("System Ready") that reveals details only when tapped or when a failure occurs.

- **Spatial Hierarchy & Breathing Room:** Use grouped surface layers (soft neutral canvas + crisp pure-white elevated containers) instead of heavy drop shadows or noisy borders.

- **Tactile Touch Targets:** Every primary cashier control (catalog tiles, PIN keys, tender buttons, CTAs) uses generous 48–56pt minimum touch targets for fast, eyes-free counter tapping.

- **Progressive Disclosure:** Always design the Clean Happy Path first, then generate conditional exception overlays/modals as separate linked screens in Google Stitch.

# 2. Design Tokens (Apple HIG-Inspired Palette & Typography)

| Token Category | Token Name | Value / Spec | Role & Application Context |
|----|----|----|----|
| Canvas | Background | \#F5F5F7 | Apple grouped light grey canvas background |
| Surface | Primary Card | \#FFFFFF | Pure white surface; 1px hairline border \#E5E5EA |
| Surface | Inset / Secondary | \#F2F2F7 | Subtle grouped pill container and input background |
| Ink | Primary Text | \#1D1D1F | Deep Charcoal (never pure black); primary legibility |
| Ink | Secondary Text | \#6E6E73 | Muted Slate Grey for timestamps, subtitles, metadata |
| Brand CTA | System Blue | \#0071E3 | Apple System Blue for primary interactive CTAs, active tabs, and iconography |
| Brand Accent | Soft Blue Tint | \#E8F2FD | Tinted icon containers, selected filter pills, active discount chips, and item count badges (paired with \#0071E3 border/icon) |
| State | Success / Ready | \#34C759 | Tint: \#ECFDF5 \| Ink: \#065F46; terminal states & sync |
| State | Warning / Unknown | \#FF9500 | Tint: \#FFF7ED \| Ink: \#9A3412; timeouts & pending states |
| State | Critical / Lockout | \#FF3B30 | Tint: \#FEF2F2 \| Ink: \#991B1B; hard faults & hardware halts |
| Typography | Display & Headings | SF Pro Display | Bold headers, cart subtotals, high-visibility totals |
| Typography | Body & Controls | SF Pro Text | Clean legibility for catalog titles, list items, controls |
| Typography | Tabular Numerals | tabular-nums | Mandatory for IDR (Rp), numeric quantities, clock sync |
| Typography | Fixed-Pitch Mono | SF Mono | Restricted to RRN, Auth codes, ledger drawers, Screen 06 |
| Geometry | Sheet Radius | 20px | Major presentation sheets, root dialogs, recovery modals |
| Geometry | Card Radius | 16px | Grouped panels, catalog tiles, register tender cards |
| Geometry | Control Radius | 12px | Standard action buttons, text fields, numpad keys |
| Geometry | Pill Radius | 999px | Full rounded status chips, system badges, filter tags |
| Elevation | Base Layer | Flat / Hairline | Border 1px solid \#E5E5EA across normal viewports |
| Elevation | Overlay Layer | 0 8px 24px rgba(0,0,0,0.06) | Diffused depth for floating drawers and blocking modals |

# 3. Target Form Factor Strategy

- **Primary Design Target:** 10-inch Countertop Tablet — Landscape (1180 x 820 / iPad Air 10.9" proportions). Supports clean 2-column split layouts so screens breathe without vertical cramming.

- **Secondary Adaptation (Handheld Smart EDC / PAX A920 / Sunmi V2s — 390 x 844 Portrait):** After locking the tablet screens in Stitch, prompt Stitch to adapt each screen into a compact single-column portrait view with sticky bottom action bars and bottom-sheet drawers.

# 4. Recommended Google Stitch Execution Order

1.  **Start with Screen 02 (POS Register)** as your visual anchor screen in Stitch to lock the spacing, typography, card geometry, and top bar style.

2.  **Save/Lock the Design System** in Stitch once Screen 02 feels crisp and Apple-clean.

3.  **Generate Happy Paths First:** Build 01A (Shift Open), 03A (EDC Payment), 03B (QRIS Payment), 04A (Receipt Confirmed), and 05A–05C (Exception Desk Tabs).

4.  **Generate Exception & Sibling States as Separate Screens:** For every modal, drawer, popover, or hardware fault (Boot Recovery, Split Payment, Held Orders, Payment Unknown Overlay, Printer Fault, Offline Queue Sheet), always duplicate the base screen first or choose 'Create new screen' in Stitch (never overwrite the base screen) so you can wire clickable flows cleanly.

5.  **Generate Screen 06 (Chaos Console) Last:** Use the Apple Developer / Xcode Instruments dark-or-high-contrast inspector variant exclusively for this staging-only screen.

# 5. Paste-Ready Master Style Header (Paste at the Top of Your First Stitch Prompt)

Design Style Directive (Apple HIG Modern POS):

Use a modern Apple iPadOS / Apple Retail POS aesthetic. Light mode with a soft neutral canvas (#F5F5F7), pure white grouped cards (#FFFFFF) with 1px hairline borders (#E5E5EA), generous whitespace, 16px-20px rounded corners, and zero visual clutter. Typography uses SF Pro style clean sans-serif with bold tabular numerals for all IDR currency amounts (e.g., Rp 163.836). Primary ink is \#1D1D1F, secondary ink is \#6E6E73, primary CTA and active control accent is Apple Blue (#0071E3) paired with Soft Blue Tint (#E8F2FD) for product/category icon badges, active segmented tabs, selected filter pills, and item count chips. Ready/paid states use System Green (#34C759 / \#ECFDF5), unknown/caution states use System Amber (#FF9500 / \#FFF7ED), and fatal/lockout states use System Red (#FF3B30). Icon-first, minimal copy, large 52px+ touch targets. NEVER display raw backend logs, MAC addresses, WAL mechanics, or diagnostic tables on default screens; tuck them behind compact status pills (such as 'System Ready \>').


