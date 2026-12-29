# Accessibility Checklist — JobHub

## PR 2 verification

- Location access has a rationale, a city-search alternative, and separate
  actions for denied permission, blocked permission and disabled services.
- Icon-only buttons identified in the source audit have tooltips. Vacancy map
  markers have a job name for screen readers.
- Automated layout tests cover sign-in, nearby introduction, search, job
  details, applications, employer dashboard and vacancy screens, profile,
  CV, saved jobs, notifications, messages and settings at 360 px and 900 px
  with 2.0× text in light and dark themes.
- Dashboard and settings icon buttons are checked for tooltips and 48×48
  minimum layout size in the layout tests.
- Core foreground/background color pairs have an automated 4.5:1 contrast test.
- Job search, details and home provide retry actions and connection guidance
  for network errors.

## Manual verification still needed

- [ ] Check TalkBack navigation, focus order, map interactions and custom
  controls on an Android device.
- [ ] Check all remaining screens and dialogs at large text sizes, including
  forms with validation errors and the keyboard open.
- [ ] Verify touch targets and visual contrast for all custom components in
  both themes on a device.

## Passing
- [x] Light and dark theme modes supported and persisted via `SettingsRepository` and `appThemeModeProvider`.
- [x] Loading (`CircularProgressIndicator`), error (with Retry buttons), and empty states are explicitly rendered across main flows (`EmployerDashboardScreen`, `VacancyDetailsScreen`, `ApplicantsScreen`, job search, applications, saved jobs, notifications).
- [x] Form fields include visible labels and validation messages (e.g., `AuthScreen`, `PostVacancyScreen`, application form).
- [x] Interactive icon buttons in app bars include tooltips (e.g., `Refresh` in `EmployerDashboardScreen`).

## Partial coverage and remaining verification
- [ ] Full `Semantics` labels audit for custom widgets, icon-only controls, map markers, and status badges for TalkBack / VoiceOver.
- [ ] Extend automated core color-pair checks to all custom components and verify contrast visually in both themes.
- [x] Verify the screens listed above at 2.0× text on narrow and wide layouts.
- [ ] Verify text clipping in remaining dialogs and populated states.
- [ ] Minimum 48x48 dp touch-target audit for all list tiles, filter chips, and action buttons.
