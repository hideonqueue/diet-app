<div align="center">

# 🥗 Diet App

**Log what you eat. Track your nutrition. Stay on track.**

A Flutter-based diet and nutrition tracking application focused on Singaporean hawker food, kopitiam meals, and everyday food choices.

</div>

---

## 📖 About the Project

Diet App is a mobile diet and nutrition tracking application designed to help users monitor their daily food consumption, understand their nutritional intake, and work towards their dietary goals.

The application focuses on making nutrition tracking more accessible through Singaporean food options, nutritional calculations, and AI-powered food recognition.

Users create an account, record and plan meals, monitor calories and macronutrients, and review their nutritional progress. Each user's meals and profile are kept separate.

The app also knows about allergies, halal, vegetarian and vegan diets, and common medical conditions, so it can warn about foods before they are logged or planned. It can suggest what to eat next, remind users at meal times, log food by voice, and compare the many varieties of a Singapore dish with AI.

### 🎨 Design

The look comes from the kopitiam: pandan green, kaya yellow and chilli red on tile white, with deep green ink for text. Headings use Bricolage Grotesque and body text uses Instrument Sans (both bundled in `assets/fonts`, Open Font License). The Today screen shows the day as a hawker melamine plate, and each meal keeps the same colour on the plate, in the meal plan and in reports. The theme lives in `lib/theme/app_theme.dart`.

## ✨ Features

### 👥 User Accounts
- Register with a display name, email and password, then log in and out.
- Three roles: **Normal User**, **Premium User** and **Admin**.
- New accounts are always Normal Users. Premium features need the Premium role and an active membership.
- Admins see an admin home screen instead of the food diary.
- Meals, meal plans and profiles belong to the logged-in user, so users on the same phone never see each other's data.
- Passwords are never stored in plain text (see [Security and Privacy](#-security-and-privacy)).

### 🍱 Food and Meal Tracking
- Search 92 starter foods, mainly Singapore hawker and kopitiam favourites.
- Record daily food consumption.
- Log meals and serving quantities.
- Calculate nutritional values based on serving sizes.
- Choose a meal category and date for each entry.
- Review and delete logged meals.
- **Recommended for you:** suggestions for the next meal that fit your remaining calories, allergies, diet and medical conditions. Customise the focus (balanced, high protein, lower calorie, less sugar, less salt), pick favourite kinds of food, and tap "Not for me" to stop a food being suggested.

### 🎙️ Voice Food Logging (AI)
- Tap the microphone and say what you ate, e.g. "two chicken rice and a kopi O kosong for lunch".
- The phone turns speech into text (Singapore English when available), then Gemini finds each food, the servings and the meal.
- Check the list, fix servings, and log everything at once. Typing the sentence works too.
- Foods not in the food list are added with the AI's estimated nutrition.

### 🍜 Compare Singapore Food Varieties (AI)
- Type a dish (chicken rice, carrot cake, prata, kopi...) and Gemini compares its common Singapore varieties: calories, protein, carbs, fat, sugar and sodium per typical serving.
- Highlights the best everyday pick, with a tip for each variety and anything to watch out for given your allergies, diet and conditions.
- Sort by fewest calories, most protein, least sugar or least salt, and log a variety straight away.

### 📅 Meal Planning
- Plan meals for any day, grouped by meal category.
- **Food alerts:** planned foods that clash with your allergies or diet are flagged in red, with a banner at the top of the day, and you are asked to confirm before planning one. Health cautions (e.g. high salt with high blood pressure) are shown in orange.
- Add, edit and remove planned foods and servings.
- See total planned calories for the day.
- Planned meals are kept separate from the food diary.

### ⚖️ Food Comparison (Premium)
- Compare calories, protein, carbohydrates and fat of two foods side by side.
- Adjust the servings of each food.

### 🤖 AI-Powered Food Recognition
- Capture or upload food photographs.
- Identify food using Google's Gemini AI.
- Automatically match recognised food against the existing SQLite food database.
- Confirm serving information before saving.
- Calculate nutritional values using matched food database entries.
- Save recognised food directly as a meal entry.

### 🔔 Reminders
- Daily reminders to log breakfast, lunch, dinner and snacks, at times you choose (Profile → tune icon).
- Each reminder lists that day's planned food, with a ⚠ alert if a planned food clashes with your allergies or diet.
- Today's reminder is skipped once you've logged that meal, and an optional evening reminder asks you to plan tomorrow if you haven't yet.
- Works on Android, iPhone and Mac. Reminders are scheduled a week ahead and refreshed whenever the app is opened.

### 📊 Nutrition Tracking
- Monitor daily calorie intake.
- Track protein, carbohydrates, and fats.
- Set and monitor nutritional goals.
- View nutritional information.
- Review nutrition reports and meal history.

### 👤 User Profile
- Manage personal profile information.
- Record a dietary preference (halal, vegetarian, vegan), allergies (peanuts, tree nuts, shellfish, fish, egg, dairy, soy, gluten, sesame), other foods to avoid, and medical conditions (diabetes, high blood pressure, high cholesterol, kidney disease).
- Every food list shows warnings for these, can hide foods to avoid, and asks you to confirm before logging or planning one. Food contents are in `lib/data/food_tags.dart` and describe the typical hawker version, so the app reminds users to check with the stall.
- Get a personal calorie goal and protein target, with BMI and safety adjustments.
- Monitor nutritional goals and progress.

---

## 🛠️ Technology Stack

| Component | Technology |
|---|---|
| Frontend | Flutter |
| Programming Language | Dart |
| Backend | Python |
| Backend Framework | FastAPI |
| AI Food Recognition | Google Gemini API |
| Database | SQLite (on the device) |
| Password Hashing | PBKDF2-HMAC-SHA256 (`cryptography` and `cryptography_flutter`) |
| API Communication | REST API |
| Backend Hosting | Render |
| Version Control | Git and GitHub |

---

## 🏗️ System Architecture

The application uses Flutter for the frontend and a FastAPI backend for AI-powered food recognition.

### AI Food Recognition Workflow

1. User captures or uploads a food photograph.
2. Flutter sends the image to the FastAPI backend.
3. The backend processes the image using Google Gemini.
4. Gemini identifies the food and returns recognition results.
5. The application matches the recognised food against its SQLite food database.
6. User confirms the recognised food and serving information.
7. The application calculates the nutritional values.
8. The meal is saved to the meal records.

### Backend Deployment

The FastAPI backend is deployed on Render, allowing the Flutter application to communicate with the AI recognition service without requiring the development computer to run the backend.

**Production Backend:**

https://diet-app-dpha.onrender.com

**API Documentation:**

https://diet-app-dpha.onrender.com/docs

### API Endpoints

| Method | Endpoint | Description |
|---|---|---|
| GET | `/` | Check whether the backend is running |
| GET | `/health` | Check backend health and Gemini configuration |
| POST | `/recognize-food` | Recognise food from an uploaded image |
| POST | `/compare-varieties` | Compare the Singapore varieties of a dish (JSON: `dish`, `candidates`, `allergens`, `diet`, `conditions`) |
| POST | `/parse-meal` | Turn a spoken or typed sentence into foods and servings (JSON: `text`, `candidates`) |

Only the user's restrictions (allergens, diet, conditions) are sent to the AI, never their name, email or body details.

---

## 📱 Screenshots

### Today

| Today's plate | Food search with alerts | Allergy alert |
|---|---|---|
| ![Today](screenshots/today.jpg) | ![Food search](screenshots/food_search.jpg) | ![Allergy alert](screenshots/allergy_alert.jpg) |

The plate's ring fills with each meal in its own colour, with calories left in the middle and protein, carbs and fat beside it. Foods that clash with your allergies or diet are marked in red, and health cautions in orange.

### AI Features

| Log by voice | Compare varieties | Photo recognition |
|---|---|---|
| ![Voice logging](screenshots/voice_logging.jpg) | ![Compare varieties](screenshots/compare_varieties.jpg) | ![Food recognition](screenshots/food_recognition.jpg) |

### Meal Planning and Reports

| Meal plan with food alert | Daily report | Monthly report |
|---|---|---|
| ![Meal plan](screenshots/meal_plan.jpg) | ![Daily report](screenshots/reports_daily.jpg) | ![Monthly report](screenshots/reports_monthly.jpg) |

### Profile and Settings

| Goals | Allergies and conditions | Recommendations | Reminders |
|---|---|---|---|
| ![Profile](screenshots/profile.jpg) | ![Allergies and conditions](screenshots/profile_diet.jpg) | ![Recommendation settings](screenshots/recommendation_settings.jpg) | ![Reminders](screenshots/reminders.jpg) |

### Accounts and Premium

| Intro | Login | Register |
|---|---|---|
| ![Intro](screenshots/intro.jpg) | ![Login](screenshots/login.jpg) | ![Register](screenshots/register.jpg) |

| Compare foods (Premium) | Admin home |
|---|---|
| ![Compare foods](screenshots/compare_foods.jpg) | ![Admin home](screenshots/admin.jpg) |

---

## 🚀 Getting Started

### Prerequisites

Before running the project, ensure you have installed:

- Flutter SDK (with Dart 3.14.2 or later)
- Python 3
- Git
- Android Studio or Visual Studio Code

### 1. Clone the Repository

```bash
git clone https://github.com/hideonqueue/diet-app.git
```

Navigate into the project directory:

```bash
cd diet-app
```

### 2. Install Flutter Dependencies

```bash
flutter pub get
```

### 3. Configure the Backend (optional)

The app uses the deployed backend by default, so steps 3 to 5 are only needed to run your own copy.

Navigate to the backend directory:

```bash
cd backend
```

Create a Python virtual environment:

```bash
python -m venv venv
```

Activate the virtual environment on Windows:

```powershell
.\venv\Scripts\Activate.ps1
```

On macOS or Linux, use `source venv/bin/activate` instead.

Install the required dependencies:

```bash
pip install -r requirements.txt
```

### 4. Configure Environment Variables

Create a `.env` file inside the `backend` directory.

Add the following:

```env
GEMINI_API_KEY=your_gemini_api_key
GEMINI_MODEL=gemini-3.5-flash-lite
```

Replace `your_gemini_api_key` with your own Google Gemini API key.

**Important:** Never upload your `.env` file or API key to GitHub.

### 5. Start the Backend Locally

From inside the `backend` directory, run:

```bash
uvicorn main:app --reload --host 0.0.0.0 --port 8000
```

The backend will be available locally at:

```text
http://127.0.0.1:8000
```

### 6. Run the Flutter Application

Open another terminal in the project root directory and execute:

```bash
flutter run
```

On first launch, tap **New here? Register** to create an account, then log in.

**Demo accounts (debug builds only):**

| Email | Role | Password |
|---|---|---|
| `normal@example.com` | Normal User | `Password123!` |
| `premium@example.com` | Premium User | `Password123!` |
| `admin@example.com` | Admin | `Password123!` |

These are created by `lib/dev_seed.dart` and must be removed before the final demo.

> If you installed an earlier version of the app, the database upgrades automatically and the first account to register adopts the meals and profile that were saved before accounts existed.

The Flutter application is configured to communicate with the deployed production backend. To use a local backend, change `baseUrl` in `lib/services/food_recognition_service.dart` (Android emulator: `http://10.0.2.2:8000`).

### 7. Run the Tests

```bash
flutter test
```

This runs the calorie and goal calculators, the food data checks, the food comparison service, the account tests (register, login, roles), the tests that keep each user's data separate, the allergy and diet checks, recommendations, reminder scheduling, settings, and the AI voice and variety screens (with a fake server). No emulator is needed.

---

## 🗂️ Project Structure

```text
lib/
  main.dart              App start-up and bottom navigation
  dev_seed.dart          Demo accounts (debug builds only)
  data/                  SQLite database, seed foods, food tags (allergens,
                         meat, salt, sugar), user repository
  models/                Food, meal log, planned meal, comparison, profile,
                         allergies and conditions, settings, AI results, account
  services/              Calculators, reports, food comparison, AI client,
                         dietary checker, recommendations, reminders,
                         auth_service, password_hasher, session_manager
  screens/               Intro, today (log meal), voice logging, variety
                         comparison, meal planning, food comparison, reports,
                         profile, recommendations and reminders, login,
                         register, admin home
  theme/                 Colours, fonts and component styles
assets/fonts/            Bricolage Grotesque and Instrument Sans
backend/                 FastAPI service: photo recognition, variety
                         comparison and meal parsing with Gemini
test/                    Unit tests
```

---

## ☁️ Backend Deployment

The AI food recognition backend is hosted on Render.

| Configuration | Details |
|---|---|
| Hosting Platform | Render |
| Framework | FastAPI |
| Deployment Source | GitHub |
| Production URL | https://diet-app-dpha.onrender.com |
| AI Service | Google Gemini API |
| Hosting Plan | Render Free |

### Deployment Notes

- The backend is deployed independently of the development computer.
- The Gemini API key is stored in Render environment variables.
- The Flutter application communicates with the production backend through HTTPS.
- The Render Free plan may put the service to sleep after inactivity.
- The first request after inactivity may take longer while the backend starts again.

**Security:** The Gemini API key must not be committed to GitHub or included in the Flutter application.

---

## 📲 Android Installation and Distribution

The Flutter application can be distributed to Android devices using an APK.

### Generate a Release APK

From the project root directory, execute:

```bash
flutter build apk --release
```

The generated APK will be available at:

```text
build/app/outputs/flutter-apk/app-release.apk
```

### Share the APK

1. Locate `app-release.apk`.
2. Upload the APK to Google Drive or another file-sharing service.
3. Share the download link with your teammates.
4. Download the APK on an Android device.
5. Allow installation from the selected source if Android requests permission.
6. Install and open the application.

### Important Installation Notes

- Android users can install the APK without accessing the Google Play Store.
- The application uses the deployed Render backend for AI food recognition.
- Users do not need the developer's Gemini API key.
- New application versions require generating and distributing an updated APK.

**Current distribution:** Android release APK generated successfully.

---

## 📌 Project Status

### ✅ Completed Features

- [x] Flutter application and navigation
- [x] User accounts: register, login, logout
- [x] Normal / Premium / Admin roles
- [x] Meals and profiles kept separate for each user
- [x] SQLite food database
- [x] Manual food search
- [x] Meal logging and nutritional calculations
- [x] Meal planning
- [x] Food comparison (Premium)
- [x] Personalised calorie goals and protein targets
- [x] Daily, weekly, and monthly nutrition reports
- [x] AI-powered food photo recognition using Google Gemini
- [x] FastAPI backend integration
- [x] Automatic AI food matching with the existing food database
- [x] User serving confirmation
- [x] Automatic nutritional calculation and meal saving
- [x] Production backend deployment on Render
- [x] Flutter integration with the deployed cloud backend
- [x] Android release APK generation
- [x] Allergies, halal / vegetarian / vegan diets and medical conditions, with food alerts
- [x] Food lists that flag or hide foods to avoid
- [x] Allergy and diet alerts on the meal plan
- [x] Personalised, customisable food recommendations
- [x] Meal reminder notifications with planned food and allergy alerts
- [x] AI comparison of Singapore dish varieties
- [x] Voice food logging with AI
- [x] Kopitiam-inspired redesign with the Today plate

### 🔄 Planned Improvements

- [ ] Multiple-food recognition in a single photograph
- [ ] Improved food matching and recognition accuracy
- [ ] User correction of AI food recognition predictions
- [ ] AI-assisted serving-size estimation
- [ ] Verified and expanded nutritional data
- [ ] Ability to add custom foods
- [ ] Ability to edit logged meals
- [ ] Data export and backup
- [ ] Cloud synchronisation, so an account works across devices
- [ ] Premium-only features (weekly meal plans, grocery list, PDF export), in addition to food comparison
- [ ] Admin tools (manage users, manage food data)
- [ ] Carbohydrate and fat targets alongside calorie and protein targets

---

## 🔐 Security and Privacy

- Passwords are salted and hashed with PBKDF2-HMAC-SHA256 (600,000 rounds in release builds). The plain password is never saved.
- Password rule: at least 8 characters with a letter and a number.
- Wrong email and wrong password show the same message, so the app does not reveal which emails are registered.
- Suspended accounts cannot log in.
- Accounts, meal plans and meal records are stored on the device only. They are not sent to a server.
- Food photos are sent to Google Gemini through the backend for recognition. Users should be informed of this.
- API credentials are stored using environment variables.
- Gemini API keys are not included in the GitHub repository.
- The backend handles communication with the Gemini API.
- The `.env` file is excluded from version control.
- The production API uses HTTPS.

---

## ⚠️ Disclaimer

AI food recognition provides estimated food identification. Nutritional values depend on the accuracy of food identification, database information, and serving-size estimates.

Users should verify recognised food and serving information before saving their meals.

The application is intended for general nutrition tracking and informational purposes. It does not replace professional medical or dietary advice.

---

## 👨‍💻 Contributors

Developed as part of the CSIT321 Final Year Project (FYP-26-S4-10), University of Wollongong, by Goh Yue Jun Eugene, Aragones Mark Jordan David, Mohamed Daril Bin Mohamed Kasim and Than Thar Tun.

**GitHub Repository:**

https://github.com/hideonqueue/diet-app
