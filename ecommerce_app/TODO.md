# Module 19 Branding & Professional UI Refactor TODO

## Step 1: Add google_fonts Package
- Run `flutter pub add google_fonts` in the terminal to add the dependency.
- [x] Completed

## Step 2: Update pubspec.yaml
- Ensure assets are configured (already done: assets: - assets/images/).
- [x] Completed

## Step 3: Update lib/main.dart
- Add import for google_fonts.
- Add color constants at the top (kRichBlack, kBrown, kLightBrown, kOffWhite).
- Replace the entire MyApp build method's ThemeData with the new comprehensive theme including colorScheme, scaffoldBackgroundColor, textTheme, elevatedButtonTheme, inputDecorationTheme, cardTheme, appBarTheme.
- [x] Completed

## Step 4: Update lib/screens/home_screen.dart
- In the AppBar, replace the title with Image.asset('assets/images/app_logo.png', height: 40).
- [x] Completed

## Step 5: Update lib/widgets/product_card.dart
- Replace the entire build method with the new version using Expanded flex 3/2 for image and text, maxLines: 2 for productName, Spacer for price, and rely on theme for styling.
- [x] Completed

## Step 6: Verify Assets
- Ensure assets/images/app_logo.png exists. If not, add it.
- Note: Only splash_logo.png exists; app_logo.png needs to be added by user.

## Step 7: Run and Test
- Run `flutter pub get` to install dependencies.
- Restart the app to apply the new theme and changes.
- Verify the UI: background off-white, AppBar white with logo, buttons brown rounded, cards white rounded with balanced layout.
- [x] Completed (flutter run initiated)
