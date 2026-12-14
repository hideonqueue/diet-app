<div align="center">

# 🥗 Diet App

**Log what you eat. See your calories and macros. Stay on track.**

A Flutter app for tracking calorie and macronutrient intake, built around common Singapore hawker and kopitiam foods. Works fully offline.

![Flutter](https://img.shields.io/badge/Flutter-Material%203-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-%5E3.14.2-0175C2?logo=dart&logoColor=white)
![Database](https://img.shields.io/badge/Storage-SQLite-003B57?logo=sqlite&logoColor=white)
![Platform](https://img.shields.io/badge/Tested%20on-Android-3DDC84?logo=android&logoColor=white)
![Status](https://img.shields.io/badge/Status-In%20development-orange)

<br>

<img src="docs/log-screen.jpg" width="260" alt="Log a meal screen showing a searchable list of Singapore foods">
&nbsp;&nbsp;&nbsp;
<img src="docs/reports-screen.jpg" width="260" alt="Daily report screen showing calories, goal and macros">

<sub>Left: the Log screen. Right: the Daily report.</sub>

</div>

---

## 📑 Table of contents

- [What is this app?](#-what-is-this-app)
- [Features](#-features)
- [How to use the app](#-how-to-use-the-app)
- [Getting started (run the code)](#-getting-started-run-the-code)
- [Install without the code (APK)](#-install-without-the-code-apk)
- [How it works](#-how-it-works)
- [Project structure](#-project-structure)
- [Tech stack](#-tech-stack)
- [Testing](#-testing)
- [Troubleshooting](#-troubleshooting)
- [Known limitations](#-known-limitations)
- [Roadmap](#-roadmap)
- [Contributing](#-contributing)
- [License](#-license)

---

## 🍜 What is this app?

Diet App helps you keep track of what you eat. You pick a food from a built-in list of Singapore dishes, say how many servings you had, and the app works out the **calories, protein, carbohydrates and fat**. It then turns your history into **daily, weekly and monthly reports** so you can see how your intake compares with your daily goal. Enter your age, weight, height and activity level once, and the app also works out a **personal calorie goal and protein target** for you.

Everything is stored **on your own device**. There is no account, no sign-up and no internet connection needed.

---

## ✨ Features

| | Feature | What it does |
|---|---|---|
| ✨ | **Animated intro** | A short animated welcome screen when the app opens: the logo pops in, then the title and tagline fade up. Tap to skip. |
| 🍛 | **Food database** | 92 Singapore hawker, kopitiam and everyday foods, including chicken rice, laksa, snacks, drinks and common staples. Each food stores calories, protein, carbs and fat per serving. |
| 🔍 | **Food search** | Type in the search bar to filter the food list by name. |
| 📝 | **Meal logging** | Choose servings (in steps of 0.5), meal type and date. A live preview shows the total before you save. |
| 🕐 | **Smart meal type** | The meal type is guessed from the time of day, and you can change it. |
| 🔢 | **Calorie & macro calculation** | Calories, protein, carbs and fat are scaled by the number of servings. |
| 👤 | **Profile** | Save your age, sex, height, weight, activity level, goal (lose, maintain or gain), food preference and allergies. Everything stays on your device. |
| 🎯 | **Personal goals** | A daily calorie goal and protein target are calculated from your profile, with safety limits (see [How goals are calculated](#how-goals-are-calculated)). |
| 🥩 | **Protein check** | The Daily report shows your protein against your target: below, within or above. Weekly and monthly reports show your average. |
| 📅 | **Daily report** | Total calories, calories remaining or over goal, a progress bar, protein progress against your target, macros, calories per meal type and a list of entries. |
| 📊 | **Weekly & monthly reports** | Total and average calories, days over goal, average macros and a bar chart with a goal line. |
| ⬅️➡️ | **Browse history** | Step back and forward through days, weeks and months. |
| 🗑️ | **Delete entries** | Remove a logged meal from the daily report. Reports update straight away. |
| ⚖️ | **Fair averages** | Days with nothing logged are left out of averages, so forgetting to log doesn't look like fasting. |
| 📴 | **Works offline** | All data is saved locally in SQLite. |
| 🧪 | **Unit tested** | The calculation and report logic is covered by automated tests. |

### The foods included

The 92 starter entries cover rice, noodles, soups, bread, eggs, snacks, mains, vegetables, fruit, drinks and common fast food. The complete catalog and per-serving estimates are maintained in [`lib/data/seed_foods.dart`](lib/data/seed_foods.dart).

> ⚠️ The nutrition values are **approximate estimates**, not verified nutrition data. See [Known limitations](#-known-limitations).

---

## 📱 How to use the app

When the app opens, a short animated intro plays for a few seconds. Tap anywhere to skip it. After that, the app has three tabs at the bottom: **Log**, **Reports** and **Profile**.

### Setting up your profile and goals

1. Open the **Profile** tab.
2. Enter your **age**, **height** and **weight**, and choose your **sex** (it is used in the calorie formula).
3. Choose your **activity level** and your **goal**: lose, maintain or gain weight.
4. Optionally choose a **food preference** and type any **allergies**.
5. Tap **Save and calculate my goals**.

The card at the top then shows your daily **calorie goal** and **protein target**, and the Reports tab uses them straight away. You can come back and change your details at any time. Until you save a profile, the app uses a standard 2,000 kcal goal.

> The app is designed for adults aged 18 and over. Targets are general estimates, not medical advice.

### Logging a meal

1. Open the **Log** tab.
2. Search for a food, or scroll the list. Each row shows the serving size, protein (P), carbs (C), fat (F) and calories.
3. **Tap a food** to open the log dialog.
4. Set the **servings** with the **−** and **+** buttons (steps of 0.5).
5. Choose the **meal type**: Breakfast, Lunch, Dinner or Snack.
6. Optionally tap the **date** to log a meal for an earlier day.
7. Check the **Total** shown in the dialog, then tap **Save**.

### Viewing reports

1. Open the **Reports** tab.
2. Choose **Daily**, **Weekly** or **Monthly** at the top.
3. Use the **‹** and **›** arrows to move to other days, weeks or months.

| Tab | What you see |
|---|---|
| **Daily** | Total calories, goal, progress bar, kcal remaining or over, protein/carbs/fat, protein progress against your target, calories by meal type, and every entry (with a delete button). |
| **Weekly** | Monday to Sunday: total kcal, average kcal per logged day, days over goal, average macros, and a bar chart. |
| **Monthly** | The same as weekly, for the whole calendar month. |

In the bar charts, the **red line** is your daily goal and **orange bars** are days over the goal.

### Deleting a meal

Open the **Daily** report for that day and tap the delete icon on the entry.

---

## 🚀 Getting started (run the code)

Follow these steps to run the app on your computer. They work on **Windows, macOS and Linux**.

### 1. Install the tools

| Tool | Why you need it | Link |
|---|---|---|
| **Flutter SDK** | Builds and runs the app. Use a recent version that satisfies the Dart SDK in `pubspec.yaml` (`^3.14.2`). | [Install Flutter](https://docs.flutter.dev/get-started/install) |
| **Android Studio** | Includes the Android SDK and the emulator. | [Download](https://developer.android.com/studio) |
| **Git** | Downloads (clones) the code. | [Download](https://git-scm.com/downloads) |

Then check your setup:

```bash
flutter doctor
```

Fix anything marked with a ✗. If it reports unaccepted Android licenses, run:

```bash
flutter doctor --android-licenses
```

### 2. Get the code

```bash
git clone https://github.com/hideonqueue/diet-app.git
cd diet-app
flutter pub get
```

### 3. Start an Android device

Choose **one** of these:

<details>
<summary><b>Option A: Android emulator (no phone needed)</b></summary>

1. Open **Android Studio**.
2. Go to **Device Manager** and click **Create device**.
3. Pick a phone (for example, a Pixel) and a system image, then finish the wizard.
4. Click the ▶ button to start the emulator and wait for it to boot.

</details>

<details>
<summary><b>Option B: Real Android phone</b></summary>

1. On the phone, open **Settings → About phone** and tap **Build number** 7 times to enable Developer options.
2. Go to **Settings → Developer options** and turn on **USB debugging**.
3. Plug the phone into your computer with a USB cable.
4. Accept the **Allow USB debugging?** prompt on the phone.

</details>

### 4. Run the app

Check that Flutter can see your device:

```bash
flutter devices
```

Then run:

```bash
flutter run
```

The first build takes a few minutes. Later builds are much faster. While the app is running, press **`r`** in the terminal to hot reload your changes, or **`R`** to restart.

> **Important:** run the app on **Android**. It uses `sqflite`, which doesn't support Windows desktop without extra setup, so `flutter run -d windows` will not work.

### Running on iPhone or iOS Simulator

iOS apps can only be built on a **Mac** with Xcode. On a Mac:

```bash
flutter pub get
open -a Simulator
flutter run
```

To run on a physical iPhone, open `ios/Runner.xcworkspace` in Xcode, set a signing team and a unique bundle identifier under **Signing & Capabilities**, then run `flutter run`. This has not been tested for this project.

---

## 📦 Install without the code (APK)

If you only want to **use** the app on an Android phone, you don't need Flutter at all. Install a prebuilt APK.

### For someone who has the APK

1. Download the APK file onto your phone.
2. Open it and tap **Install**.
3. If Android blocks it, allow **Install unknown apps** for the app you opened it from (Chrome, Drive, WhatsApp and so on).
4. If Google Play Protect shows a warning, tap **More details → Install anyway**.

### For the developer: building the APK

```bash
flutter build apk --release
```

The file is created at:

```
build/app/outputs/flutter-apk/app-release.apk
```

Share it through Google Drive, a chat app, or attach it to a **GitHub Release** (repo → Releases → Create a new release). Don't commit the APK into the source code.

> **Updating the app:** to let teammates update without losing data, always build new APKs on the same computer. A build from a different computer may be refused by Android, and uninstalling the old app deletes its data.

---

## ⚙️ How it works

### The big picture

```mermaid
flowchart LR
    A[Log screen] -->|choose food + servings| B[CalorieCalculator]
    B -->|calories + macros| C[(SQLite database)]
    P[Profile screen] -->|saves profile| C
    C -->|logs for a date range| D[ReportService]
    C -->|profile| G[GoalCalculator]
    G -->|calorie goal + protein target| D
    D -->|CalorieReport| E[Reports screen]
    C -.->|change notification| E
```

1. On the **Log screen**, you pick a food and servings.
2. `CalorieCalculator` multiplies the food's per-serving values by the servings.
3. The result is saved as a **meal log** in the local SQLite database.
4. The database notifies the **Reports screen** that something changed, so reports refresh immediately.
5. `ReportService` reads the logs for the chosen date range and builds a `CalorieReport`.
6. If a profile is saved, `GoalCalculator` turns it into a calorie goal and protein target, and `ReportService` attaches them to every report.

### How the numbers are calculated

| What | Formula |
|---|---|
| Calories for one entry | `calories per serving × servings` |
| Protein / carbs / fat for one entry | `grams per serving × servings` |
| Calories remaining | `goal − consumed` (negative means over the goal) |
| Goal progress | `consumed ÷ goal` (1.0 means the goal is reached) |
| Macro energy | `protein × 4 + carbs × 4 + fat × 9` kcal |
| Macro share | each macro's energy ÷ total macro energy |
| Average per logged day | `total ÷ number of days with at least one entry` |

The calculator rejects invalid input: servings must be greater than 0 and calories per serving can't be negative.

### How goals are calculated

When you save your profile, `GoalCalculator` (`lib/services/goal_calculator.dart`) works out your targets:

| Step | How |
|---|---|
| Resting energy (BMR) | Mifflin-St Jeor equation: `10 × weight (kg) + 6.25 × height (cm) − 5 × age`, then `+ 5` for men or `− 161` for women |
| Maintenance calories | `BMR × activity factor` |
| Activity factor | Sedentary 1.2, lightly active 1.375, moderately active 1.55, very active 1.725, extra active 1.9 |
| Calorie goal | Maintenance, minus 500 kcal to lose weight or plus 300 kcal to gain, rounded to the nearest 50 kcal |
| Protein target | `grams per kg × weight`, rounded to the nearest 5 g |
| Grams of protein per kg | 0.8 for sedentary or lightly active, 1.2 for moderately active and above, plus 0.4 when losing or gaining weight |
| Protein status | **Below** under 90% of the target, **within** from 90% to 120%, **above** over 120% |

**Safety rules**

- The calorie goal is never set below **1,200 kcal** for women or **1,500 kcal** for men. The Profile tab explains when this happens.
- If BMI is **below 18.5**, a "lose weight" choice is switched to "maintain" with an explanation.
- The profile only accepts ages **18 to 100**, heights **120 to 230 cm** and weights **30 to 300 kg**.

These are general estimates for healthy adults, not medical advice.

### Report date ranges

| Report | Range |
|---|---|
| Daily | The selected calendar day |
| Weekly | **Monday to Sunday** of the week containing the selected day |
| Monthly | The whole calendar month containing the selected day |

### Why meals store their own totals

Each meal log saves its **own calories and macros at the time of logging**, not just a link to the food. This means old reports stay the same even if a food's nutrition values are corrected later.

### The animated intro

When the app starts, `IntroScreen` (`lib/screens/intro_screen.dart`) plays a short animation and then fades into the main app. The animation starts after the first frame is drawn, so it plays smoothly even when startup is slow, and it can be skipped with a tap.

To customise it, edit `intro_screen.dart`:

| To change | Where |
|---|---|
| Title or tagline text | The `'Diet App'` and `'Eat well. Track easy.'` text in `build` |
| Logo icon | `Icons.restaurant_menu` (try `Icons.eco` or `Icons.local_dining`) |
| Animation speed | `_animationTime` at the top of the file |
| How long it stays after animating | `_holdTime` at the top of the file |
| Colors | They come from the app theme. Change `Colors.green` in `main.dart`. |

> **Tip:** debug builds (`flutter run`) can look choppy at launch. Use `flutter run --release` to preview the intro the way it will look to users.

### Database

The app uses a local SQLite database file named `diet_app.db`. It has three tables:

**`foods`**: the food database

| Column | Type | Notes |
|---|---|---|
| `id` | INTEGER | Primary key |
| `name` | TEXT | e.g. "Chicken rice" |
| `category` | TEXT | e.g. "Rice", "Noodles" |
| `serving` | TEXT | e.g. "1 plate" |
| `calories` | REAL | Per serving |
| `protein`, `carbs`, `fat` | REAL | Grams per serving |

**`meal_logs`**: what the user ate

| Column | Type | Notes |
|---|---|---|
| `id` | INTEGER | Primary key |
| `food_id` | INTEGER | References `foods(id)` |
| `food_name` | TEXT | Copied from the food at logging time |
| `servings` | REAL | Number of servings eaten |
| `calories`, `protein`, `carbs`, `fat` | REAL | **Totals** for this entry |
| `meal_type` | TEXT | breakfast, lunch, dinner or snack |
| `logged_at` | TEXT | ISO-8601 local date and time (indexed) |

**`user_profile`**: the user's profile (never more than one row)

| Column | Type | Notes |
|---|---|---|
| `id` | INTEGER | Always 1 |
| `age` | INTEGER | Years |
| `sex` | TEXT | male or female |
| `height_cm`, `weight_kg` | REAL | |
| `activity` | TEXT | sedentary, light, moderate, active or veryActive |
| `goal` | TEXT | lose, maintain or gain |
| `dietary_preference` | TEXT | none, halal, vegetarian or vegan |
| `allergies` | TEXT | Free text |

The database is on **version 4**. Version 4 adds the `user_profile` table. Version 1 stored calories only; version 2 added protein, carbs and fat and calculated them for existing meal logs. Version 3 adds newly introduced starter foods to existing installs by name, preserving existing foods and meal history. All upgrades keep logged meals.

---

## 🗂️ Project structure

```
diet-app/
├── lib/
│   ├── main.dart                      # App entry point, intro, and bottom navigation (Log / Reports / Profile)
│   ├── data/
│   │   ├── app_database.dart          # SQLite access, schema and migrations
│   │   └── seed_foods.dart             # Starter food catalog (approximate nutrition values)
│   ├── models/
│   │   ├── food_item.dart             # A food and its nutrients per serving
│   │   ├── meal_log.dart              # A logged meal and the meal types
│   │   └── user_profile.dart          # The user's profile (age, weight, goal and so on)
│   ├── services/
│   │   ├── calorie_calculator.dart    # Pure calorie and macro maths (no UI or database)
│   │   ├── goal_calculator.dart       # Calorie goal, protein target and safety rules (no UI)
│   │   └── report_service.dart        # Builds daily, weekly and monthly reports
│   └── screens/
│       ├── intro_screen.dart          # Animated intro shown when the app opens
│       ├── log_meal_screen.dart       # Food search and the log-a-meal dialog
│       ├── profile_screen.dart        # Profile form and your personal targets
│       └── reports_screen.dart        # Report tabs and the bar chart
├── test/
│   ├── calorie_calculator_test.dart   # Calculation and report tests
│   ├── goal_calculator_test.dart      # Goal, protein target, safety rule and validation tests
│   └── seed_foods_test.dart           # Starter food catalog validation
├── docs/                              # Screenshots used in this README
├── android/  ios/  web/  linux/  macos/  windows/   # Flutter platform folders
├── pubspec.yaml                       # Dependencies and app metadata
└── README.md
```

The calculation and report logic is deliberately kept separate from the UI and the database. That makes it easy to read and easy to test.

---

## 🧰 Tech stack

| Area | Choice |
|---|---|
| Framework | [Flutter](https://flutter.dev) with Material 3 |
| Language | [Dart](https://dart.dev) (SDK `^3.14.2`) |
| Local database | [`sqflite`](https://pub.dev/packages/sqflite) |
| File paths | [`path`](https://pub.dev/packages/path) |
| Date formatting | [`intl`](https://pub.dev/packages/intl) |
| UI components | [`material_ui`](https://pub.dev/packages/material_ui) |
| Linting | [`flutter_lints`](https://pub.dev/packages/flutter_lints) |
| State management | Built-in Flutter (`StatefulWidget`, `FutureBuilder`, `ValueNotifier`) |
| Animations | Built-in Flutter animations (`AnimationController` with fade, scale and slide transitions) |

---

## 🧪 Testing

Run all tests:

```bash
flutter test
```

The tests in `test/` cover calculation and report behavior, plus checks that starter food names are unique, values are non-negative, and calories roughly match the listed macros.

The calculation and report tests check:

- Calories per portion, totals, remaining calories and goal progress
- Rejection of invalid input (zero servings, negative calories)
- Protein, carbs and fat scaling, and totals across several entries
- The 4 / 4 / 9 kcal-per-gram macro energy shares, including no divide-by-zero when nothing is logged
- Report date ranges for daily, weekly (Monday to Sunday) and monthly
- Averages that ignore days with nothing logged

The goal tests (`goal_calculator_test.dart`) check:

- BMR, maintenance calories and BMI against hand-worked examples
- Calorie goals for maintaining, losing and gaining weight
- The 1,200 / 1,500 kcal minimums and the underweight-BMI rule
- Protein targets and the below / within / above status
- Profile form validation (age, height and weight limits)
- That a profile survives being saved to and loaded from the database map

To check code style:

```bash
flutter analyze
```

---

## 🛠️ Troubleshooting

<details>
<summary><b><code>flutter doctor</code> shows a red ✗</b></summary>

Follow the message it prints under the ✗. For Android license problems, run `flutter doctor --android-licenses` and accept all.

</details>

<details>
<summary><b>"The current Dart SDK version is…" or a version error on <code>flutter pub get</code></b></summary>

Your Flutter is too old for this project. Run `flutter upgrade`, then `flutter pub get` again.

</details>

<details>
<summary><b><code>flutter run</code> says "No devices found"</b></summary>

Start an emulator from Android Studio's Device Manager, or plug in a phone with USB debugging on, then run `flutter devices` to check it appears.

</details>

<details>
<summary><b>The app crashes or doesn't work on Windows desktop</b></summary>

This is expected. `sqflite` doesn't support Windows desktop without extra setup. Run the app on an Android emulator or phone instead.

</details>

<details>
<summary><b>The build fails after changing dependencies</b></summary>

Clean and rebuild:

```bash
flutter clean
flutter pub get
flutter run
```

</details>

<details>
<summary><b>Meals disappeared after reinstalling</b></summary>

All data is stored on the device, so uninstalling the app deletes it. There is no cloud backup or sync.

</details>

<details>
<summary><b>Reports still show a 2,000 kcal goal</b></summary>

Open the **Profile** tab, fill in every field and tap **Save and calculate my goals**. Until a profile is saved, the app uses the standard 2,000 kcal goal.

</details>

<details>
<summary><b>My calorie goal is higher than I expected</b></summary>

The app never sets a goal below 1,200 kcal (women) or 1,500 kcal (men), and it won't set a weight-loss goal if your BMI is under 18.5. The Profile tab shows a note when it applies one of these rules.

</details>

<details>
<summary><b><code>git push</code> is rejected ("fetch first")</b></summary>

The remote has commits you don't have locally. Run `git pull --rebase`, then `git push`.

</details>

<details>
<summary><b>Screenshots don't show in the README on GitHub</b></summary>

Check that the file names in the `docs/` folder match the names used in this README exactly (including capital letters and the `.jpg` extension), and that the files were committed.

</details>

---

## ⚠️ Known limitations

- **Unverified nutrition data.** The 92 starter foods use approximate development values, not verified figures. Replace them with data from a trusted source (for example, the Health Promotion Board's Energy & Nutrient Composition of Foods database) before relying on the numbers.
- **Goals are estimates.** The calorie goal and protein target come from standard formulas for healthy adults aged 18 and over. They are not medical advice and don't account for pregnancy, medical conditions or special diets.
- **Food preferences aren't used yet.** The food preference and allergies you enter are saved, but nothing filters the food list by them yet.
- **Fixed food list.** The app includes 92 foods, and you can't add your own foods in the app.
- **No editing.** A logged meal can be deleted but not edited. Delete it and log it again.
- **Local only.** There is no account, backup, sync or export. Data lives on one device.
- **Android focus.** The app has been run on Android. iOS needs a Mac, and Windows desktop isn't supported because of `sqflite`.

---

## 🗺️ Roadmap

- [x] Personalised calorie goal and protein target based on the user's profile
- [x] Larger Singapore food list (92 foods)
- [ ] Verified nutrition data
- [ ] Add custom foods
- [ ] Edit logged meals
- [ ] Data export or backup
- [ ] Carbs and fat targets alongside the calorie and protein targets
- [ ] Personalised food recommendations (using the saved food preference and allergies)
- [ ] Meal planning
- [ ] Local accounts (login)

---

## 🤝 Contributing

Teammates and contributors are welcome.

1. Get access to the repo (the owner can add you under **Settings → Collaborators**).
2. Clone the repo and run it using [Getting started](#-getting-started-run-the-code).
3. Create a branch for your change:
   ```bash
   git checkout -b my-change
   ```
4. Make your changes, then run the checks:
   ```bash
   flutter analyze
   flutter test
   ```
5. Commit and push:
   ```bash
   git add .
   git commit -m "Describe your change"
   git pull --rebase
   git push -u origin my-change
   ```
6. Open a pull request on GitHub.

Tip: always run `git pull --rebase` before pushing to avoid rejected pushes.

---

## 📄 License

No license has been chosen yet. Until one is added, all rights are reserved by the author. To make the project open source, add a `LICENSE` file (for example, MIT) and update this section.

---

<div align="center">

Made with Flutter 💚

</div>
