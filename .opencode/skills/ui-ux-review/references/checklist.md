# Per-module UI/UX checklist

Apply to every module and every empty/list/detail/form state.

## Layout and rendering

- No blank screen, overlay stuck open, or content overflowing the viewport.
- Sidebar, page header, filters and table/cards align with the design system.
- Long values (names, amounts, dates) truncate or wrap instead of breaking the
  layout.
- Empty state has an icon, a title, a subtitle and a clear call to action.
- Responsive widths hold when the window narrows.

## Language

- All visible strings come from i18n and appear in the account language.
- No single screen mixes two languages.
- Interpolated values (names, amounts, counts) render in the right position.
- Backend errors shown in toasts/dialogs are localized too.

## Interaction

- Primary action creates the record and shows a success toast.
- Validation errors are specific and localized.
- Edit and delete actions respect the permission model (admin-only deletes are
  hidden for agents, not merely disabled).
- Filters with invalid values return a clear error instead of an empty list.
- Dialogs trap focus, close with Escape, and reset their state when reopened.

## Data display

- Money is formatted per its own currency; different currencies never sum into
  one figure.
- Dates and times follow the account locale.
- Status badges and colors are consistent across modules.
