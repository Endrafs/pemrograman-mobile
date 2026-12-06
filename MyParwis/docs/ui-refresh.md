# UI Refresh — Liquid Glass & Floating Navigation

## Summary

The customer app UI has been refreshed with a modern, elegant liquid-glass look while
keeping the existing Pure Black AMOLED theme, Plus Jakarta Sans typography, configurable
accent color, and MVP architecture.

### What changed

- **Reusable `LiquidGlass` surface** — real `BackdropFilter` blur, gradient hairline
  border, specular sheen, soft shadow, and optional accent glow.
- **`AuroraBackground`** — soft accent orbs behind the black canvas so glass surfaces
  have something to refract instead of blending into pure black.
- **`FloatingNavBar`** — the Material `NavigationBar` was replaced with a floating glass
  pill. It has a sliding active indicator, springy press feedback (`AnimatedScale`),
  `elasticOut` icon pop, accent glow, and selection haptics.
- **Main shell** now uses `extendBody: true`; main scroll views get extra bottom padding
  so content can scroll clear of the floating bar.
- **Applied consistently** to Login, Register, Home, Fleet, Bus Detail, Booking Form,
  Bookings, Booking Detail, and Profile.
- **Theme polish** — taller app bars, 16px input radius, filled/text button themes,
  dialog and bottom-sheet themes, and a visible drag handle.

### Design tokens

| Token | Value |
| --- | --- |
| `AppColors.glass` | `#14141B` |
| `AppColors.glassBorder` | `#33FFFFFF` |
| `AppColors.glassHighlight` | `#1FFFFFFF` |
| `AppColors.glassShadow` | `#99000000` |
| `AppColors.ambientBlue` | `#0EA5E9` |

The accent color still comes from app settings (default `#7C3AED`), so the glass glow,
active nav pill, and aurora orbs follow the configured brand color.

## Screenshots

| Login | Register |
| --- | --- |
| ![Login](screenshots/ui-login.png) | ![Register](screenshots/ui-register.png) |

| Home | Fleet |
| --- | --- |
| ![Home](screenshots/ui-home.png) | ![Fleet](screenshots/ui-fleet.png) |

| Bus detail | Booking form |
| --- | --- |
| ![Bus detail](screenshots/ui-bus-detail.png) | ![Booking form](screenshots/ui-booking-form.png) |

| Date picker | Bookings |
| --- | --- |
| ![Date picker](screenshots/ui-date-picker.png) | ![Bookings](screenshots/ui-bookings.png) |

| Booking detail (paid) | Booking detail (waiting) |
| --- | --- |
| ![Booking paid](screenshots/ui-booking-detail.png) | ![Booking waiting](screenshots/ui-booking-waiting.png) |

| Profile |
| --- |
| ![Profile](screenshots/ui-profile.png) |

## Verification

- `flutter analyze` — 0 errors / 0 warnings (55 pre-existing info-only lints).
- `flutter test` — 2 tests passed.
- `flutter build web` — success.
- End-to-end flow verified in Chrome at 430×932: login, register, all four tabs,
  fleet → bus detail → booking form → date picker, and booking detail for both paid and
  waiting bookings.

> Note: the UI was verified in a headless Chrome mobile viewport because this machine has
> no Android emulator/SDK licenses. The layout uses standard Flutter widgets and should
> behave the same on a physical Android device.

## Key files

| File | Purpose |
| --- | --- |
| `lib/core/theme/glassmorphism.dart` | `LiquidGlass`, `AuroraBackground`, compatibility `GlassmorphismContainer` |
| `lib/shared/widgets/floating_nav_bar.dart` | Floating nav bar with press/selection animations |
| `lib/features/shell/main_shell.dart` | Wires `FloatingNavBar` and `extendBody` |
| `lib/core/theme/app_theme.dart` | Global theme polish |
| `lib/core/theme/app_colors.dart` | Glass and ambient color tokens |
| `lib/features/home/home_page.dart` | Aurora background, glass search bar, hero sheen |
| `lib/features/buses/bus_list_page.dart` | Aurora background and glass cards |
| `lib/features/buses/bus_detail_page.dart` | Glass price/facility panels and floating action bar |
| `lib/features/bookings/bookings_page.dart` | Aurora background and glass booking cards |
| `lib/features/bookings/booking_form_page.dart` | Aurora background, glass panels, floating action bar |
| `lib/features/bookings/booking_detail_page.dart` | Glass status/trip/payment cards and floating upload bar |
| `lib/features/profile/profile_page.dart` | Aurora background and glass panels |
| `lib/features/auth/login_page.dart` | Aurora background and glass demo card |
| `lib/features/auth/register_page.dart` | Aurora background and glass form panel |
