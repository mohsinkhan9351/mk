# PRANA-G Flutter UI (Mobile Only)

This folder contains a Flutter (Dart) UI-only rebuild of the current app.

## What is included
- Login screen
- Bottom tabs: Home, My Cattle, Alerts, Profile
- Health Check flow screen
- Matching color palette, gradients, card styling, and mock interactions

## What is not included
- Backend integration
- Camera/image API processing
- Real auth

## Run
1. Install Flutter SDK.
2. From this folder:
   - `flutter create .`
   - `flutter pub get`
   - `flutter run`

## Complete Project Analysis

### Languages and Technologies Used
- **Frontend**: Flutter (Dart) - Cross-platform mobile app framework
- **Backend**: 
  - Firebase Functions (Node.js) - Serverless functions for notifications
  - Supabase - Backend-as-a-Service for database and authentication
- **Database**:
  - Supabase (PostgreSQL-based) - Cloud database with real-time sync
  - SQLite (via sqflite) - Local database for offline storage
- **AI/ML**: TensorFlow Lite (TFLite) - On-device machine learning for cattle health detection
- **Authentication**: Supabase Auth with Google Sign-In integration
- **Additional Libraries**:
  - HTTP client for API calls
  - Local notifications (flutter_local_notifications)
  - Image picker and processing
  - Audio recording (record package)
  - Text-to-speech (flutter_tts)
  - Connectivity checking
  - File handling and storage

### Workflow Pipeline
- **Development**: Local development using Flutter CLI tools
- **Build Process**: 
  - Flutter builds for Android, iOS, Web, Windows, Linux, macOS
  - Gradle for Android builds
  - Xcode for iOS builds
- **Deployment**:
  - Firebase Functions deployed via Firebase CLI
  - Supabase database schemas applied via SQL scripts
  - App distributed through respective platform stores
- **CI/CD**: No explicit CI/CD configuration found - likely manual deployment process

### Database System
- **Primary Database**: Supabase (PostgreSQL)
  - **Tables**:
    - `profiles`: User profile information (name, role, phone, location, etc.)
    - `user_cattle`: Cattle records with health scores, muzzle IDs, locations
    - `user_alerts`: Health alerts and notifications for cattle
    - `user_cow_records`: Cattle embeddings for identification
    - `user_health_logs`: Detailed health check results with acoustic and skin analysis
    - `user_assistant_messages`: Chat/assistant interaction logs
  - **Security**: Row Level Security (RLS) enabled with user-based policies
  - **Sync**: Real-time data synchronization between app and cloud

- **Local Database**: SQLite
  - Used for offline data storage and caching
  - Syncs with Supabase when online

### How the Entire System Runs
1. **User Authentication**:
   - User logs in via Supabase Auth (email/password or Google Sign-In)
   - Profile data stored in Supabase `profiles` table

2. **Data Synchronization**:
   - App syncs cattle data, alerts, and health logs from Supabase
   - Local SQLite database caches data for offline access
   - Real-time updates via Supabase subscriptions

3. **Health Monitoring Workflow**:
   - User initiates health check for cattle
   - App captures acoustic data (mooing sounds) and skin images
   - On-device AI models (TFLite) process data:
     - Muzzle detection and embedding for cattle identification
     - Acoustic analysis for health classification (4 classes)
     - Skin analysis for health scoring
   - Results stored locally and synced to Supabase `user_health_logs`

4. **Alert System**:
   - Health risks trigger alerts stored in `user_alerts` table
   - Firebase Cloud Function `notifyNewAlert` sends push notifications
   - App receives notifications via Firebase Messaging

5. **Offline Functionality**:
   - App works offline using local SQLite storage
   - Data syncs when connectivity is restored
   - Local notifications for alerts

6. **Multi-Platform Support**:
   - Single codebase runs on Android, iOS, Web, Desktop
   - Platform-specific features (camera, notifications) handled by plugins

7. **AI Integration**:
   - Pre-trained TFLite models bundled as assets
   - Models: muzzle_detector.tflite, muzzle_embedder.tflite, cow_acoustic_4class.tflite, cattleskin_model_float16.tflite
   - Real-time inference for health predictions without internet dependency

The system provides a comprehensive cattle health monitoring solution combining mobile AI, cloud storage, and real-time notifications for dairy farmers.
