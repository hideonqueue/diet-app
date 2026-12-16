<div align="center">

# 🥗 Diet App

**Log what you eat. Track your nutrition. Stay on track.**

A Flutter-based diet and nutrition tracking application focused on Singaporean hawker food, kopitiam meals, and everyday food choices.

</div>

---

## 📖 About the Project

Diet App is a mobile diet and nutrition tracking application designed to help users monitor their daily food consumption, understand their nutritional intake, and work towards their dietary goals.

The application focuses on making nutrition tracking more accessible through Singaporean food options, nutritional calculations, and AI-powered food recognition.

Users can record meals, monitor calories and macronutrients, and review their nutritional progress.

## ✨ Features

### 🍱 Food and Meal Tracking
- Search and select food items from the food database.
- Record daily food consumption.
- Log meals and serving quantities.
- Calculate nutritional values based on serving sizes.
- Save and review meal records.

### 🤖 AI-Powered Food Recognition
- Capture or upload food photographs.
- Identify food using Google's Gemini AI.
- Automatically match recognised food against the existing SQLite food database.
- Confirm serving information before saving.
- Calculate nutritional values using matched food database entries.
- Save recognised food directly as a meal entry.

### 📊 Nutrition Tracking
- Monitor daily calorie intake.
- Track protein, carbohydrates, and fats.
- Set and monitor nutritional goals.
- View nutritional information.
- Review nutrition reports and meal history.

### 👤 User Profile
- Manage personal profile information.
- View dietary information.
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
| Database | SQLite |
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

---

## 📱 Screenshots

| Home | Meal Logging |
|---|---|
| ![Home](screenshots/home.jpg) | ![Meal Logging](screenshots/meal_logging.jpg) |

| AI Food Recognition | Nutrition Report |
|---|---|
| ![Food Recognition](screenshots/food_recognition.jpg) | ![Nutrition Report](screenshots/nutrition_report.jpg) |

| Profile |
|---|
| ![Profile](screenshots/profile.jpg) |

---

## 🚀 Getting Started

### Prerequisites

Before running the project, ensure you have installed:

- Flutter SDK
- Dart SDK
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

### 3. Configure the Backend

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

The Flutter application is configured to communicate with the deployed production backend:

```text
https://diet-app-dpha.onrender.com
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
- [x] User accounts: register, login, logout, Normal / Premium / Admin roles
- [x] SQLite food database
- [x] Manual food search
- [x] Meal logging and nutritional calculations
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

### 🔄 Planned Improvements

- [ ] Multiple-food recognition in a single photograph
- [ ] Improved food matching and recognition accuracy
- [ ] User correction of AI food recognition predictions
- [ ] AI-assisted serving-size estimation
- [ ] Verified and expanded nutritional data
- [ ] Ability to add custom foods
- [ ] Ability to edit logged meals
- [ ] Data export and backup
- [ ] Personalised food recommendations
- [ ] Meal planning
- [ ] User accounts and cloud synchronisation
- [ ] Carbohydrate and fat targets alongside calorie and protein targets

---

## 👥 Accounts

- Register, log in and log out. Meals and profiles belong to the logged-in user.
- New accounts are always Normal Users. Premium needs the Premium role AND an active membership. Admins see an admin home instead of the food diary.
- Passwords are salted PBKDF2-HMAC-SHA256 (600,000 rounds in release builds, 10,000 in debug). Rules: 8+ characters with a letter and a number.
- Debug builds create demo accounts `normal@example.com`, `premium@example.com`, `admin@example.com` (password `Password123!`) from `lib/dev_seed.dart`. Remove before the final demo.
- Meals saved before accounts existed are adopted by the first account that registers.
- Accounts are stored on the device only (no server), so an account exists on that phone only.
- Run `flutter test` (needs `flutter pub get` first).

---

## 🔐 Security and Privacy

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

Developed as part of a university diet and nutrition application project.

**GitHub Repository:**

https://github.com/hideonqueue/diet-app