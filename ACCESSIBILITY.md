# Accessibility Checklist — JobHub (Milestone 2 First Pass)

## Passing
- [x] Light and dark theme modes supported and persisted via `SettingsRepository` and `appThemeModeProvider`.
- [x] Loading (`CircularProgressIndicator`), error (with Retry buttons), and empty states are explicitly rendered across main flows (`EmployerDashboardScreen`, `VacancyDetailsScreen`, `ApplicantsScreen`, job search, applications, saved jobs, notifications).
- [x] Form fields include visible labels and validation messages (e.g., `AuthScreen`, `PostVacancyScreen`, application form).
- [x] Interactive icon buttons in app bars include tooltips (e.g., `Refresh` in `EmployerDashboardScreen`).

## Not Yet Passing (Planned for Final Submission)
- [ ] Full `Semantics` labels audit for custom widgets, icon-only controls, map markers, and status badges for TalkBack / VoiceOver.
- [ ] Automated and manual color-contrast check (WCAG AA >= 4.5:1 for body text, >= 3:1 for large text) across both light and dark themes.
- [ ] Dynamic text-scaling verification (`textScaler` up to 2.0x) to ensure no text clipping or overflow on smaller screens.
- [ ] Minimum 48x48 dp touch-target audit for all list tiles, filter chips, and action buttons.
