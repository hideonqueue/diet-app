<div align="center">

# 🥗 Diet App

**Log what you eat. See your calories and macros. Stay on track.**

A Flutter diet and nutrition tracking application built around Singapore hawker, kopitiam and everyday foods. Track your meals, monitor your nutritional intake and use AI-powered food recognition to simplify meal logging.

![Flutter](https://img.shields.io/badge/Flutter-Material%203-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-3.14.2-0175C2?logo=dart&logoColor=white)
![SQLite](https://img.shields.io/badge/Database-SQLite-003B57?logo=sqlite&logoColor=white)
![Python](https://img.shields.io/badge/Backend-Python-3776AB?logo=python&logoColor=white)
![FastAPI](https://img.shields.io/badge/API-FastAPI-009688?logo=fastapi&logoColor=white)
![Gemini](https://img.shields.io/badge/AI-Google%20Gemini-8E75B2?logo=google&logoColor=white)
![Platform](https://img.shields.io/badge/Tested%20on-Android-3DDC84?logo=android&logoColor=white)
![Status](https://img.shields.io/badge/Status-In%20development-orange)

</div>

---

## 📑 Table of Contents

- [What is this app?](#-what-is-this-app)
- [Screenshots](#-screenshots)
- [Features](#-features)
- [How to use the app](#-how-to-use-the-app)
- [Getting started](#-getting-started)
- [Setting up AI food recognition](#-setting-up-ai-food-recognition)
- [Install without the code (APK)](#-install-without-the-code-apk)
- [How it works](#️-how-it-works)
- [Project structure](#️-project-structure)
- [Tech stack](#-tech-stack)
- [Testing](#-testing)
- [Troubleshooting](#️-troubleshooting)
- [Known limitations](#️-known-limitations)
- [Roadmap](#️-roadmap)
- [Contributing](#-contributing)
- [License](#-license)

---

## 🥗 What is this app?

Diet App is a calorie and macronutrient tracking application designed around common Singaporean foods.

Users can select meals from a built-in food database or take a picture of their food and let AI identify it.

The application then attempts to match the identified food against its existing database.

Users can confirm the food, adjust their serving size and log their meal.

The application tracks:

- Calories
- Protein
- Carbohydrates
- Fat

It also provides daily, weekly and monthly reports, helping users monitor their nutritional intake against personalised calorie and protein goals.

The application combines:

- **Flutter:** Mobile application and user interface.
- **SQLite:** Local storage for food entries, meal logs and user profiles.
- **FastAPI:** Python backend for AI food recognition.
- **Google Gemini:** AI-powered food identification from images.

### Offline and online functionality

The core tracking functionality works locally without an internet connection. However, AI food recognition requires an internet connection and an accessible backend server.

---

## 📱 Screenshots

<table>
  <tr>
    <td align="center">
      <img src="screenshots/home.jpg" width="300" alt="Home Screen">
      <br><b>Home Screen</b>
    </td>
    <td align="center">
      <img src="screenshots/food_recognition.jpg" width="300" alt="AI Food Recognition">
      <br><b>AI Food Recognition</b>
    </td>
  </tr>
  <tr>
    <td align="center">
      <img src="screenshots/meal_logging.jpg" width="300" alt="Meal Logging">
      <br><b>Meal Logging</b>
    </td>
    <td align="center">
      <img src="screenshots/nutrition_report.jpg" width="300" alt="Nutrition Reports">
      <br><b>Nutrition Reports</b>
    </td>
  </tr>
  <tr>
    <td align="center" colspan="2">
      <img src="screenshots/profile.jpg" width="300" alt="User Profile">
      <br><b>User Profile</b>
    </td>
  </tr>
</table>

---

## ✨ Features

| Feature | Description | Status |
|---|---|---|
| Animated introduction | Animated welcome screen when the application starts. | ✅ Completed |
| Singapore food database | 92 starter foods covering hawker, kopitiam and everyday meals. | ✅ Completed |
| Food search | Search and filter the existing food database. | ✅ Completed |
| AI food recognition | Identify food from a camera photo or gallery image using Google Gemini. | ✅ Completed |
| Automatic food matching | Match the AI-identified food against existing SQLite food entries. | ✅ Completed |
| Meal logging | Select servings, meal type and date before saving a meal. | ✅ Completed |
| Calorie calculation | Calculate calories based on the selected serving size. | ✅ Completed |
| Macronutrient tracking | Calculate protein, carbohydrates and fat. | ✅ Completed |
| User profile | Store age, sex, height, weight, activity level and dietary preferences. | ✅ Completed |
| Personalised goals | Calculate daily calorie and protein targets. | ✅ Completed |
| Daily reports | Display calories, macros, goal progress and logged meals. | ✅ Completed |
| Weekly reports | Display weekly nutritional summaries and averages. | ✅ Completed |
| Monthly reports | Display monthly nutritional summaries and averages. | ✅ Completed |
| Delete meal entries | Remove previously logged meals. | ✅ Completed |
| Local database | Store application data using SQLite. | ✅ Completed |
| Multiple-food recognition | Identify several separate foods in one photograph. | 🚧 Planned |

### AI-powered food recognition

The application includes an AI food recognition feature.

Users can:

1. Take a photograph using their camera.
2. Select an existing photograph from their gallery.
3. Send the image to the Python backend.
4. Let Google Gemini identify the food.
5. Automatically search the existing food database for a matching entry.
6. Review the matching food and its nutritional information.
7. Confirm the serving size and log the meal.

The recognition system prioritises Singaporean and Southeast Asian dishes, including:

- Chicken rice
- Nasi lemak
- Laksa
- Char kway teow
- Roti prata
- Mee goreng
- Bak kut teh
- Kaya toast
- Satay

**Important:** AI recognition identifies the food but does not reliably determine its exact weight, serving size or nutritional content. Users must review the result and confirm their serving size.

### The food database

The application currently contains 92 starter food entries covering:

- Rice dishes
- Noodles
- Soups
- Bread and toast
- Eggs
- Snacks
- Main dishes
- Vegetables
- Fruits
- Drinks
- Common fast food

The complete catalog is maintained in [`lib/data/seed_foods.dart`](lib/data/seed_foods.dart).

Nutrition values are approximate estimates and should not be treated as verified nutritional data.

---

## 📱 How to use the app

### 1. Set up your profile

1. Open the Profile tab.
2. Enter your age, height and weight.
3. Select your sex.
4. Choose your activity level.
5. Select your goal: lose, maintain or gain weight.
6. Optionally enter dietary preferences and allergies.
7. Save your profile.

The application calculates a personalised calorie goal and protein target.

### 2. Log a meal manually

1. Open the Log tab.
2. Search for a food or browse the database.
3. Select the food.
4. Choose the number of servings.
5. Select the meal type.
6. Choose the date if necessary.
7. Review the nutritional information.
8. Tap Save.

### 3. Log a meal using AI

1. Open the Log tab.
2. Tap Scan Food or Gallery.
3. Take or select a photograph.
4. Tap Recognize Food with AI.
5. Wait for Gemini to identify the food.
6. Review the AI recognition result.
7. Check the automatically matched database entry.
8. Confirm the food and serving size.
9. Log the meal.

AI recognition requires an active backend server and internet access.

### 4. View nutritional reports

Open the Reports tab and select:

| Report | Information |
|---|---|
| Daily | Calories, goal progress, macros and logged meals. |
| Weekly | Weekly calorie totals, averages and nutritional summaries. |
| Monthly | Monthly calorie totals, averages and nutritional summaries. |

Use the navigation arrows to browse previous or upcoming reporting periods.

---

## 🚀 Getting started

### Requirements

| Tool | Purpose |
|---|---|
| Flutter SDK | Build and run the mobile application. |
| Dart SDK | Application programming language. |
| Android Studio | Android SDK and emulator. |
| Git | Clone and manage the repository. |
| Python | Run the AI recognition backend. |
| Google Gemini API key | Enable AI food recognition. |

### 1. Clone the repository

```bash
git clone https://github.com/hideonqueue/diet-app.git
cd diet-app
```

### 2. Install Flutter dependencies

```bash
flutter pub get
```

### 3. Check your Flutter environment

```bash
flutter doctor
```

Resolve any required Android SDK or licensing issues before running the application.

### 4. Connect an Android device

You can use either:

- An Android emulator through Android Studio.
- A physical Android phone with USB debugging enabled.

Check connected devices:

```bash
flutter devices
```

### 5. Run the application

```bash
flutter run
```

---

## 🤖 Setting up AI food recognition

The AI recognition system uses a separate Python backend built with FastAPI and Google Gemini.

### Backend structure

```text
backend/
├── main.py
└── .env
```

### 1. Install Python dependencies

From the project root, create a virtual environment:

```bash
python -m venv venv
```

Activate it on Windows PowerShell:

```powershell
.\venv\Scripts\Activate.ps1
```

Install the required packages:

```bash
pip install fastapi uvicorn python-multipart python-dotenv google-genai
```

### 2. Configure your Gemini API key

Create a `.env` file inside the `backend` folder.

```env
GEMINI_API_KEY=your_gemini_api_key
GEMINI_MODEL=gemini-3.5-flash-lite
```

Replace the placeholder with your own Gemini API key.

**Security:** Never commit your `.env` file or API key to GitHub.

### 3. Start the backend server

Navigate into the backend directory:

```bash
cd backend
```

Start FastAPI:

```bash
uvicorn main:app --reload --host 0.0.0.0 --port 8000
```

The API will be available at:

```text
http://127.0.0.1:8000
```

FastAPI documentation:

```text
http://127.0.0.1:8000/docs
```

Health check:

```text
http://127.0.0.1:8000/health
```

### 4. Configure Flutter to connect to the backend

Open:

```text
lib/services/food_recognition_service.dart
```

Find the `baseUrl` configuration.

Change the address according to your environment.

| Environment | Base URL |
|---|---|
| Android emulator | `http://10.0.2.2:8000` |
| Windows desktop | `http://127.0.0.1:8000` |
| Physical Android phone | `http://YOUR_COMPUTER_IP:8000` |

For a physical phone:

1. Connect your phone and computer to the same Wi-Fi network.
2. Find your computer's local IPv4 address.
3. Replace the IP address in `baseUrl`.
4. Allow incoming connections to port 8000 through your firewall if necessary.
5. Restart the Flutter application.

**Note:** The backend must remain running while using AI food recognition.

---

## 📦 Install without the code (APK)

To build an Android APK:

```bash
flutter build apk --release
```

The generated APK is located at:

```text
build/app/outputs/flutter-apk/app-release.apk
```

The APK can be transferred to an Android phone for installation.

Remember that AI recognition also requires an accessible backend server. Installing the APK alone does not provide the backend.

---

## ⚙️ How it works

### Application architecture

```mermaid
flowchart TD
    A[Flutter Application]

    A --> B[Log Meal Screen]
    A --> C[Profile Screen]
    A --> D[Reports Screen]

    B --> E[Food Database]
    B --> F[AI Food Recognition]

    F --> G[FastAPI Backend]
    G --> H[Google Gemini API]
    H --> G

    G --> F
    F --> I[Automatic Food Matching]
    I --> E

    E --> J[SQLite Database]
    B --> J
    C --> J

    J --> K[Calorie Calculator]
    J --> L[Report Service]
    J --> M[Goal Calculator]

    K --> J
    L --> D
    M --> D
```

### AI recognition workflow

```mermaid
flowchart TD
    A[User selects or captures image]
    B[Flutter sends image]
    C[FastAPI receives image]
    D[Gemini analyses image]
    E[Gemini returns food identification]
    F[Flutter receives recognition result]
    G[Search SQLite food database]
    H[Display matching food]
    I[User confirms serving size]
    J[Calculate nutrition]
    K[Save meal to SQLite]

    A --> B --> C --> D --> E
    E --> F --> G --> H --> I --> J --> K
```

### Nutrition calculations

| Calculation | Formula |
|---|---|
| Calories | Calories per serving × servings |
| Protein | Protein per serving × servings |
| Carbohydrates | Carbs per serving × servings |
| Fat | Fat per serving × servings |
| Calories remaining | Daily goal − consumed calories |
| Macro energy | Protein × 4 + Carbs × 4 + Fat × 9 |

### Personalised goals

The application uses the Mifflin-St Jeor equation to estimate basal metabolic rate (BMR).

Maintenance calories are calculated using an activity multiplier.

Weight goals adjust the estimated maintenance calories:

- Weight loss: maintenance calories − 500 kcal.
- Weight maintenance: maintenance calories.
- Weight gain: maintenance calories + 300 kcal.

Protein targets are estimated using body weight and activity level.

These calculations are general estimates for adults and are not medical advice.

### Database

The application uses SQLite with three main tables:

- `foods`: Food names, categories, serving sizes and nutritional values.
- `meal_logs`: Recorded meals, serving quantities and nutritional totals.
- `user_profile`: User information, activity level, goals and dietary preferences.

The database currently uses version 4.

Database migrations preserve existing meal logs when upgrading the schema.

---

## 🗂️ Project structure

```text
diet-app/
│
├── backend/
│   ├── main.py
│   └── .env
│
├── lib/
│   ├── main.dart
│   │
│   ├── data/
│   │   ├── app_database.dart
│   │   └── seed_foods.dart
│   │
│   ├── models/
│   │   ├── food_item.dart
│   │   ├── meal_log.dart
│   │   └── user_profile.dart
│   │
│   ├── services/
│   │   ├── calorie_calculator.dart
│   │   ├── goal_calculator.dart
│   │   ├── report_service.dart
│   │   └── food_recognition_service.dart
│   │
│   └── screens/
│       ├── intro_screen.dart
│       ├── log_meal_screen.dart
│       ├── profile_screen.dart
│       └── reports_screen.dart
│
├── screenshots/
│   ├── home.jpg
│   ├── food_recognition.jpg
│   ├── meal_logging.jpg
│   ├── nutrition_report.jpg
│   └── profile.jpg
│
├── test/
│   ├── calorie_calculator_test.dart
│   ├── goal_calculator_test.dart
│   └── seed_foods_test.dart
│
├── docs/
├── android/
├── ios/
├── web/
├── linux/
├── macos/
├── windows/
│
├── pubspec.yaml
├── .gitignore
└── README.md
```

---

## 🧰 Tech stack

| Area | Technology |
|---|---|
| Mobile framework | Flutter |
| Programming language | Dart |
| User interface | Material 3 |
| Local database | SQLite |
| Database package | sqflite |
| Image selection | image_picker |
| HTTP communication | http |
| Backend language | Python |
| Backend framework | FastAPI |
| AI model | Google Gemini |
| AI integration | Google GenAI SDK |
| Data processing | JSON |
| Environment configuration | python-dotenv |
| Testing | Flutter Test |

---

## 🧪 Testing

Run Flutter tests:

```bash
flutter test
```

Check code quality:

```bash
flutter analyze
```

The application includes automated tests for:

- Calorie and macronutrient calculations.
- Serving-size calculations.
- Daily, weekly and monthly report logic.
- Personalised calorie and protein goals.
- Database starter food validation.

AI recognition should also be tested manually using different food photographs.

---

## 🛠️ Troubleshooting

<details>
<summary><b>Flutter cannot find an Android device</b></summary>

Check:

```bash
flutter devices
```

Enable USB debugging or start an Android emulator.

</details>

<details>
<summary><b>AI recognition cannot connect to the backend</b></summary>

Check that:

- The FastAPI server is running.
- The Flutter `baseUrl` is correct.
- Your phone and computer are connected to the same Wi-Fi network.
- Windows Firewall allows incoming connections on port 8000.

</details>

<details>
<summary><b>Gemini API errors</b></summary>

Check your Gemini API key and model configuration in `backend/.env`.

Temporary model availability issues may require trying again later.

</details>

<details>
<summary><b>AI recognition takes too long</b></summary>

Check your internet connection and the backend terminal for errors.

</details>

<details>
<summary><b>Meals disappear after reinstalling</b></summary>

Application data is stored locally. Uninstalling the application deletes its local database.

</details>

<details>
<summary><b>Flutter dependencies cause build errors</b></summary>

Try:

```bash
flutter clean
flutter pub get
flutter run
```

</details>

---

## ⚠️ Known limitations

- **Approximate nutrition data:** The 92 starter foods contain estimated nutritional values, not verified figures.
- **AI recognition accuracy:** Food identification can be incorrect, particularly with unclear images or similar-looking dishes.
- **Serving-size estimation:** AI does not reliably determine exact food weight or portion size. Users must confirm their servings.
- **Single-food recognition:** The current implementation identifies one food per photograph. Multiple-food recognition is planned.
- **Internet requirement:** AI recognition requires an internet connection and an accessible backend.
- **Backend deployment:** The current backend is designed for local development and testing, not production deployment.
- **Local storage:** Meal logs and profiles are stored on the device without cloud synchronisation.
- **Limited food catalog:** Users cannot currently add custom foods.
- **No meal editing:** Existing meal entries can be deleted but cannot be edited.
- **Dietary preferences:** Preferences and allergies are stored but are not yet used to automatically filter food recommendations.

---

## 🗺️ Roadmap

### Completed

- [x] Flutter application and navigation.
- [x] SQLite food database.
- [x] 92 Singapore food entries.
- [x] Manual food search.
- [x] Meal logging and nutritional calculations.
- [x] User profile and personalised goals.
- [x] Daily, weekly and monthly reports.
- [x] AI food photo recognition using Gemini.
- [x] FastAPI backend integration.
- [x] Automatic AI food matching with the existing database.

### Planned

- [ ] Multiple-food recognition in one photograph.
- [ ] Improved food matching and recognition accuracy.
- [ ] User confirmation and correction of AI predictions.
- [ ] AI-assisted serving-size estimation.
- [ ] Verified nutritional data.
- [ ] Add custom foods.
- [ ] Edit logged meals.
- [ ] Data export and backup.
- [ ] Personalised food recommendations.
- [ ] Meal planning.
- [ ] User accounts and cloud synchronisation.
- [ ] Production backend deployment.

---

## 🤝 Contributing

Contributions, suggestions and bug reports are welcome.

If you would like to contribute:

1. Fork the repository.
2. Create a new feature branch.
3. Make your changes.
4. Test your changes.
5. Submit a pull request describing your improvements.

---

## 📄 License

No license has currently been specified for this project.