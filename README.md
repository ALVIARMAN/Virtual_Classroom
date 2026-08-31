# Virtual Classroom

Virtual Classroom is a comprehensive education management platform that integrates the best features of Google Classroom and Microsoft Teams.

## ✅ Completed Functionality

### 🔐 Authentication & User Management
- **Secure Access:** JWT-based authentication system.
- **Social Login:** Integrated Google OAuth (One Tap) for seamless sign-in.
- **User Profiles:** Full profile management including avatar customization.

### 🎓 Classroom Management
- **Virtual Rooms:** Create and join classrooms using unique invitation codes.
- **Organization Hierarchy:** Structured management of Departments and Sessions.
- **Classroom Stream:** Real-time feed for announcements and updates.

### 📚 Academic Content & Assignments
- **Resource Sharing:** Post announcements and attach materials (PDFs, Images).
- **Assignment Workflow:**
    - Teachers can create assignments with deadlines and attachments.
    - Students have a dedicated portal for submitting work.
    - Full grading system for teacher evaluation and feedback.

### 💬 Real-time Communication
- **Instant Messaging:** Direct (1-on-1) and Classroom-wide chat channels.
- **WebSocket Integration:** Powered by WebSockets for low-latency message delivery.
- **File Sharing:** Send attachments directly within chat conversations.

### 🎥 Video & Audio Conferencing
- **One-to-One & Group Calls:** Seamlessly initiate video calls for private consultations or full-class lectures.
- **LiveKit Infrastructure:** Powered by LiveKit Cloud for low-latency, high-quality WebRTC audio and video.
- **Cross-Platform Support:** Fully functional across Android and Web interfaces.

### 🔔 Notification System
- **Real-time Alerts:** Instant push notifications via Firebase Cloud Messaging (FCM).
- **Persistent History:** In-app notification center to track assignments, grades, and messages.
- **Local Notifications:** Support for on-device alerts.

### 📁 Resource Library
- **Centralized Storage:** A unified library for course materials, ensuring easy access to all shared resources.

---

## 🏗️ Tech Stack
- **Frontend:** Flutter (Android, iOS, Web)
- **Backend:** Django (Python)
- **Database & Auth:** Supabase (PostgreSQL)
- **Storage:** Supabase Storage (S3-compatible)
- **Real-time:** WebSockets & Firebase
