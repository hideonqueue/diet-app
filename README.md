# diet_app
# Diet App

A Flutter app for logging meals and tracking calorie and macronutrient intake, built around common Singapore hawker and kopitiam foods.

Pick a food, set the number of servings, and the app works out calories, protein, carbs and fat. Daily, weekly and monthly reports then show how your intake compares to your goal.

<!-- Add screenshots here, e.g.
<p>
  <img src="docs/log-screen.png" width="240" alt="Log a meal">
  <img src="docs/reports-screen.png" width="240" alt="Daily report">
</p>
-->

## Features

- **Singapore food database**: searchable list of local dishes (chicken rice, laksa, nasi lemak, kaya toast, teh tarik and more), with nutrients stored per serving.
- **Meal logging**: choose servings in 0.5 steps, a meal type (breakfast, lunch, dinner, snack) and a date. The meal type is guessed from the time of day.
- **Calorie and macro calculation**: calories, protein, carbs and fat are scaled by servings and saved with each entry, so old reports don't change if the food database is later corrected.
- **Daily report**: total calories, calories remaining or over goal, macro breakdown, calories by meal type, and a list of entries you can delete.
- **Weekly and monthly reports**: per-day bar chart with a goal line (days over goal are highlighted), days over goal, and average macros. Weeks run Monday to Sunday.
- **Fair averages**: days with nothing logged are left out of averages, so forgetting to log doesn't look like fasting.
- **Offline storage**: everything is stored locally in SQLite, with a database migration path (v1 to v2 added macros without losing logged meals).

## Tech stack

| Area | Choice |
| --- | --- |
| Framework | Flutter (Material 3) |
| Language | Dart (SDK `^3.14.2`) |
| Local database | [`sqflite`](https://pub.dev/packages/sqflite) |
| Date formatting | [`intl`](https://pub.dev/packages/intl) |
| Linting | `flutter_lints` |

## Getting started

### Prerequisites

- [Flutter SDK](https://docs.flutter.dev/get-started/install) with a Dart version that satisfies `pubspec.yaml`
- An emulator, simulator or a connected device

### Run the app

```bash
git clone <your-repo-url>
cd diet-app
flutter pub get
flutter run
```

Check your setup with `flutter doctor` if anything fails.

### Run the tests

```bash
flutter test
```

The unit tests in `test/calorie_calculator_test.dart` cover calorie and macro maths, input validation, report date ranges and averaging.

## Project structure

```
lib/
├── main.dart                     # App entry point and bottom navigation (Log / Reports)
├── data/
│   └── app_database.dart         # SQLite access, schema, migrations, seed foods
├── models/
│   ├── food_item.dart            # A food and its nutrients per serving
│   └── meal_log.dart             # A logged meal entry and meal types
├── services/
│   ├── calorie_calculator.dart   # Pure calorie/macro functions (no UI or DB)
│   └── report_service.dart       # Builds daily/weekly/monthly reports
└── screens/
    ├── log_meal_screen.dart      # Search foods and log a meal
    └── reports_screen.dart       # Report tabs and bar chart
test/
└── calorie_calculator_test.dart
```

The calculation and report logic is kept separate from the UI and database, which is what makes it easy to unit test.

## Known limitations

- **Placeholder nutrition data.** The seeded foods are approximate development values, not verified figures. Replace them with data from a trusted source (for example, the Health Promotion Board's Energy & Nutrient Composition of Foods database) before relying on the numbers.
- **Fixed daily goal.** The goal is currently a default of 2,000 kcal rather than being calculated from the user's profile.
- **Small food list.** Only a dozen foods are included so far, and there is no way to add custom foods in the app.

## Roadmap

- [ ] Personalised diet goals based on the user's profile
- [ ] Verified nutrition data for a larger Singapore food list
- [ ] Custom foods
- [ ] Editing logged meals (currently entries can only be deleted)

## License

<!-- Choose a license (e.g. MIT) and add a LICENSE file, then update this line. -->
Not yet specified.
