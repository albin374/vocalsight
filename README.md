# Flutter Auth App with FastAPI Backend

A complete authentication application with Flutter frontend and FastAPI backend featuring user registration and login functionality.

## Project Structure

```
.
├── backend/                    # FastAPI Backend
│   ├── main.py                # Main API application
│   ├── database.py            # Database models and configuration
│   ├── requirements.txt       # Python dependencies
│   └── README.md             # Backend documentation
│
└── flutter_auth_app/          # Flutter Frontend
    ├── lib/
    │   ├── models/           # Data models
    │   │   └── user.dart
    │   ├── screens/          # UI screens
    │   │   ├── login_screen.dart
    │   │   ├── register_screen.dart
    │   │   └── home_screen.dart
    │   ├── services/         # API services
    │   │   └── api_service.dart
    │   └── main.dart         # App entry point
    └── pubspec.yaml          # Flutter dependencies
```

## Features

### Backend (FastAPI)
- ✅ User registration with username and phone number
- ✅ Login with phone number
- ✅ SQLite database for data persistence
- ✅ CORS enabled for Flutter communication
- ✅ RESTful API design
- ✅ Automatic API documentation (Swagger/ReDoc)

### Frontend (Flutter)
- ✅ Beautiful Material Design UI
- ✅ Login screen with phone number authentication
- ✅ Registration screen with username and phone number
- ✅ **Voice input for username and phone number fields** 🎤
- ✅ **OCR Text Scanner - Scan photos and read text aloud** 📸
- ✅ **WhatsApp Messages Viewer with voice announcements** 💬
- ✅ Form validation
- ✅ Loading states and error handling
- ✅ Success/error notifications
- ✅ Home screen displaying user information
- ✅ Logout functionality
- ✅ **YOLO Object Detection - Advanced object detection using YOLOv8** 🎯

## Setup Instructions

### Backend Setup

1. **Navigate to backend directory:**
   ```bash
   cd backend
   ```

2. **Install Python dependencies:**
   ```bash
   pip install -r requirements.txt
   ```

3. **Run the FastAPI server:**
   ```bash
   python main.py
   ```

   The API will be available at: `http://localhost:8000`

4. **View API documentation:**
   - Swagger UI: http://localhost:8000/docs
   - ReDoc: http://localhost:8000/redoc

### Flutter Setup

1. **Navigate to Flutter app directory:**
   ```bash
   cd flutter_auth_app
   ```

2. **Install dependencies:**
   ```bash
   flutter pub get
   ```

3. **Configure API URL:**
   - For Android Emulator: The default `localhost:8000` won't work
   - Open `lib/services/api_service.dart`
   - Change `baseUrl` to:
     - For Android Emulator: `http://10.0.2.2:8000`
     - For iOS Simulator: `http://localhost:8000`
     - For Physical Device: `http://YOUR_COMPUTER_IP:8000`

4. **Run the Flutter app:**
   ```bash
   flutter run
   ```

## 🎤 Voice Input Feature

The app now supports **voice input** for entering username and phone numbers!

- **Tap the microphone icon** 🎤 next to any input field
- **Speak clearly** - the text will appear automatically
- **Username**: Spaces are converted to underscores ("John Doe" → "John_Doe")
- **Phone Number**: Only digits are extracted ("one two three" → "123")

**First-time use:** Grant microphone permission when prompted.

For detailed voice input instructions, see [VOICE_INPUT_GUIDE.md](VOICE_INPUT_GUIDE.md)

## 📸 OCR Text Scanner (NEW!)

**Scan photos containing text and have the system read it aloud!**

### Features:
- 📷 Take photos with camera or select from gallery
- 🔍 Automatic text extraction using Google ML Kit
- 🔊 Text-to-Speech: Listen to extracted text
- 📄 Perfect for documents, books, menus, signs

### How to Use:
1. Login and tap **"OCR Text Scanner"** on home screen
2. Choose **Camera** or **Gallery**
3. Select/take a photo with text
4. Wait for text extraction
5. Tap **"Read Text Aloud"** to listen

**Detailed guide:** [NEW_FEATURES_GUIDE.md](NEW_FEATURES_GUIDE.md)

## 🎯 YOLO Object Detection (NEW!)

**Advanced object detection using YOLOv8 model to identify humans, animals, and objects!**

### Features:
- 🤖 Powered by Ultralytics YOLOv8 pretrained model
- 📷 Camera and gallery image selection
- 🔍 Real-time object detection for hundreds of object categories
- 📊 Confidence scores for each detection
- 🎤 Voice assistant integration

### How to Use:
1. Login and tap **"YOLO Detection"** on home screen
2. Choose **Camera** or **Gallery**
3. Select/take a photo
4. View detected objects with confidence scores

### Supported Objects:
- Humans (person, man, woman, child, etc.)
- Animals (dog, cat, bird, horse, cow, etc.)
- Vehicles (car, bicycle, motorcycle, etc.)
- Household items
- Electronics
- And hundreds more!

## 💬 WhatsApp Messages Viewer (NEW!)

**View WhatsApp messages with voice announcements for new messages!**

### Features:
- 📱 Display unread WhatsApp messages
- 🔊 Voice announcement: "New message from [sender]"
- 👥 Support for personal and group messages
- 📝 Mark as read, delete messages
- ⏰ Timestamp display ("5 min ago")
- 💾 Persistent storage

### How to Use:
1. Login and tap **"WhatsApp Messages"** on home screen
2. Grant notification permission
3. Add test messages with + button
4. Listen to voice announcements
5. Tap messages to view details

**Note:** Currently demo mode. Real WhatsApp integration requires notification listener service.

**Detailed guide:** [NEW_FEATURES_GUIDE.md](NEW_FEATURES_GUIDE.md) | **Quick Summary:** [FEATURES_SUMMARY.md](FEATURES_SUMMARY.md)

## API Endpoints

### POST /register
Register a new user with username and phone number.

**Request Body:**
```json
{
  "username": "john_doe",
  "phone_number": "1234567890"
}
```

**Response:**
```json
{
  "id": 1,
  "username": "john_doe",
  "phone_number": "1234567890",
  "message": "Registration successful"
}
```

### POST /login
Login with phone number.

**Request Body:**
```json
{
  "phone_number": "1234567890"
}
```

**Response:**
```json
{
  "id": 1,
  "username": "john_doe",
  "phone_number": "1234567890",
  "message": "Login successful"
}
```

## Testing the Application

### Test Flow:

1. **Start the Backend:**
   ```bash
   cd backend
   python main.py
   ```

2. **Start the Flutter App:**
   ```bash
   cd flutter_auth_app
   flutter run
   ```

3. **Test Registration:**
   - Click "Don't have an account? Register"
   - Enter a username (minimum 3 characters)
   - Enter a phone number (minimum 10 digits)
   - Click "Register"
   - You should be redirected to the home screen

4. **Test Login:**
   - Click "Logout" on the home screen
   - Enter the phone number you registered with
   - Click "Login"
   - You should see the home screen with your user information

5. **Test Validation:**
   - Try registering with an existing username or phone number
   - Try logging in with a non-existent phone number
   - Try entering invalid data (short username, short phone number)

## Dependencies

### Backend
- FastAPI 0.104.1
- Uvicorn 0.24.0
- SQLAlchemy 2.0.23
- Pydantic 2.5.0

### Flutter
- http: ^1.1.0 (for API calls)
- provider: ^6.1.1 (for state management)
- speech_to_text: ^7.0.0 (for voice input)
- permission_handler: ^11.0.1 (for permissions)
- google_mlkit_text_recognition: ^0.13.0 (for OCR)
- image_picker: ^1.0.7 (for camera/gallery)
- flutter_tts: ^4.0.2 (for text-to-speech)
- flutter_local_notifications: ^17.0.0 (for notifications)
- shared_preferences: ^2.2.2 (for storage)
- cupertino_icons: ^1.0.8

## Database

The backend uses SQLite database (`auth.db`) which will be created automatically on first run. The database contains a `users` table with the following schema:

- `id`: Integer, Primary Key
- `username`: String, Unique, Indexed
- `phone_number`: String, Unique, Indexed

## Troubleshooting

### Common Issues:

1. **Cannot connect to backend from Flutter app:**
   - Make sure the backend is running on port 8000
   - Check the `baseUrl` in `api_service.dart`
   - For Android emulator, use `http://10.0.2.2:8000`
   - For physical device, ensure both devices are on the same network

2. **"Phone number already registered" error:**
   - The phone number already exists in the database
   - Try a different phone number or delete the `auth.db` file to reset

3. **Import errors in Python:**
   - Make sure all dependencies are installed: `pip install -r requirements.txt`

4. **Flutter build errors:**
   - Run `flutter clean` then `flutter pub get`

5. **Voice input not working:**
   - Make sure microphone permission is granted
   - Check that you have an internet connection
   - Speak clearly in a quiet environment
   - See [VOICE_INPUT_GUIDE.md](VOICE_INPUT_GUIDE.md) for detailed troubleshooting

## Future Enhancements

- Add password authentication
- Implement JWT token-based authentication
- Add email verification
- Implement password reset functionality
- Add profile editing
- Implement social login (Google, Facebook)
- Improve security with password hashing
- Add user profile pictures
- Implement real-time notifications

## License

This project is open source and available for educational purposes.
