# Virtual Classroom — Comprehensive Implementation Plan
## MS Teams-like Educational Collaboration Platform

**Stack:** Django + Django REST Framework + Django Channels + MySQL + Redis + Celery + Flutter
**Frontend:** `virtual_room/` (existing Flutter project)
**Backend:** To be built as `alvi_teams_backend/`

---

## 1. Executive Summary

This plan bridges the existing **Flutter frontend** (`virtual_room/`) with a new **Django backend** to build a Microsoft Teams-like educational collaboration platform. The platform supports:

- **Personal-first:** Teachers and students use the platform without any organization
- **Institutional layer:** Universities/companies can self-register and manage departments, sessions, and org-wide channels
- **Real-time collaboration:** Chat, notifications, presence, and typing indicators via WebSockets
- **Classroom management:** Create/join classes, announcements, assignments, submissions, grading

---

## 2. Tech Stack & Responsibilities

| Layer | Technology | Responsibility |
|-------|-----------|----------------|
| **Frontend** | Flutter (existing `virtual_room/`) | Cross-platform UI (iOS, Android, Web, Desktop) |
| **Frontend State** | Provider / Riverpod (migrate to Riverpod) | Reactive state management |
| **Frontend HTTP** | Dio (migrate from `http`) | REST API client with interceptors |
| **Frontend WS** | `web_socket_channel` | WebSocket connection for real-time features |
| **Backend API** | Django + Django REST Framework | RESTful API endpoints |
| **Backend Real-time** | Django Channels + Daphne | WebSocket consumers |
| **Backend DB** | MySQL 8.0 | Primary relational database |
| **Backend Cache** | Redis | Channel layer, API cache, rate limiting |
| **Backend Tasks** | Celery + Redis | Async jobs (emails, notifications, file scanning) |
| **Reverse Proxy** | Nginx | SSL termination, static files, route `/api/` → Gunicorn, `/ws/` → Daphne |
| **WSGI Server** | Gunicorn | Standard HTTP requests |
| **ASGI Server** | Daphne | WebSocket connections |
| **Containerization** | Docker + Docker Compose | Local dev environment |

---

## 3. Project Structure

### 3.1 Backend Structure (`alvi_teams_backend/`)

```
alvi_teams_backend/
├── manage.py
├── requirements.txt
├── Dockerfile
├── docker-compose.yml
├── .env.example
├── nginx/
│   └── nginx.conf
│
├── core_project/                 # Django project settings
│   ├── __init__.py
│   ├── settings.py
│   ├── urls.py
│   ├── asgi.py                   # ASGI application for Channels
│   ├── wsgi.py
│   └── celery.py                 # Celery configuration
│
├── accounts/                     # User model, auth, JWT
│   ├── models.py
│   ├── serializers.py
│   ├── views.py
│   ├── urls.py
│   └── tests.py
│
├── organizations/                # Org, Department, Academic Session
│   ├── models.py
│   ├── serializers.py
│   ├── views.py
│   ├── urls.py
│   └── tests.py
│
├── classrooms/                   # Classroom creation, join codes
│   ├── models.py
│   ├── serializers.py
│   ├── views.py
│   ├── urls.py
│   └── tests.py
│
├── enrollments/                  # Student enrollment, approvals
│   ├── models.py
│   ├── serializers.py
│   ├── views.py
│   ├── urls.py
│   └── tests.py
│
├── announcements/                # Feed posts, comments, reactions
│   ├── models.py
│   ├── serializers.py
│   ├── views.py
│   ├── urls.py
│   └── tests.py
│
├── assignments/                  # Assignment creation
│   ├── models.py
│   ├── serializers.py
│   ├── views.py
│   ├── urls.py
│   └── tests.py
│
├── submissions/                  # File uploads, late tracking
│   ├── models.py
│   ├── serializers.py
│   ├── views.py
│   ├── urls.py
│   └── tests.py
│
├── grades/                       # Grading, feedback, analytics
│   ├── models.py
│   ├── serializers.py
│   ├── views.py
│   ├── urls.py
│   └── tests.py
│
├── resources/                    # Files, folders, links
│   ├── models.py
│   ├── serializers.py
│   ├── views.py
│   ├── urls.py
│   └── tests.py
│
├── chat/                         # Conversations, messages, WebSocket consumers
│   ├── models.py
│   ├── serializers.py
│   ├── views.py
│   ├── consumers.py              # Django Channels consumers
│   ├── routing.py                # WebSocket routing
│   ├── urls.py
│   └── tests.py
│
├── notifications/                # In-app + push notifications
│   ├── models.py
│   ├── serializers.py
│   ├── views.py
│   ├── consumers.py
│   ├── urls.py
│   └── tests.py
│
├── attendance/                   # Attendance tracking (future)
│   ├── models.py
│   ├── serializers.py
│   ├── views.py
│   ├── urls.py
│   └── tests.py
│
└── common/                       # Shared utilities
    ├── models.py                 # Base models (TimestampedModel)
    ├── permissions.py            # Custom permission classes
    ├── scoping.py                # Enrollment-first access control
    ├── middleware.py             # TenantMiddleware, JWTAuthMiddleware
    ├── pagination.py             # Standard pagination
    ├── exceptions.py             # Custom exception handlers
    └── utils.py                  # Helpers (join code generator, etc.)
```

### 3.2 Frontend Structure (`virtual_room/` — Updated)

```
virtual_room/
├── android/                      # Android platform code
├── ios/                          # iOS platform code
├── web/                          # Web platform code
├── macos/                        # macOS platform code
├── test/                         # Widget & integration tests
│
├── lib/
│   ├── main.dart
│   │
│   ├── core/                     # Shared infrastructure
│   │   ├── theme/
│   │   │   └── virtual_class_theme.dart    # (existing)
│   │   ├── constants.dart        # API base URLs, timeouts (merge from config/)
│   │   ├── router.dart           # go_router navigation
│   │   ├── network/
│   │   │   ├── dio_client.dart   # Dio with interceptors (JWT auto-refresh)
│   │   │   ├── api_service.dart  # REST API methods (migrate from existing)
│   │   │   └── websocket_service.dart      # WebSocket manager
│   │   └── utils/
│   │       ├── date_formatter.dart
│   │       ├── file_validator.dart
│   │       └── validators.dart
│   │
│   ├── features/                 # Feature-first architecture
│   │   ├── auth/
│   │   │   ├── data/
│   │   │   │   ├── models/
│   │   │   │   │   └── user_model.dart
│   │   │   │   ├── repositories/
│   │   │   │   │   └── auth_repository.dart
│   │   │   │   └── datasources/
│   │   │   │       └── auth_remote_datasource.dart
│   │   │   ├── domain/
│   │   │   │   └── entities/
│   │   │   │       └── user_entity.dart
│   │   │   └── presentation/
│   │   │       ├── providers/
│   │   │       │   └── auth_provider.dart
│   │   │       ├── screens/
│   │   │       │   ├── login_screen.dart       # (existing)
│   │   │       │   └── register_screen.dart    # (existing)
│   │   │       └── widgets/
│   │   │
│   │   ├── home/
│   │   │   └── presentation/
│   │   │       ├── screens/
│   │   │       │   ├── main_screen.dart        # (existing — sidebar + bottom nav)
│   │   │       │   ├── dashboard_screen.dart   # (existing)
│   │   │       │   ├── home_screen.dart        # (existing)
│   │   │       │   ├── classes_screen.dart     # (existing)
│   │   │       │   ├── activity_screen.dart    # (existing)
│   │   │       │   ├── profile_screen.dart     # (existing)
│   │   │       │   ├── create_class_screen.dart # (existing)
│   │   │       │   ├── join_class_screen.dart  # (existing)
│   │   │       │   └── post_screen.dart        # (existing)
│   │   │       └── widgets/
│   │   │           ├── virtual_class_card.dart  # (existing)
│   │   │           ├── virtual_class_button.dart # (existing)
│   │   │           └── custom_button.dart       # (existing)
│   │   │
│   │   ├── classroom/
│   │   │   └── presentation/
│   │   │       ├── screens/
│   │   │       │   ├── class_detail_screen.dart
│   │   │       │   ├── announcements_tab.dart
│   │   │       │   ├── assignments_tab.dart
│   │   │       │   ├── resources_tab.dart
│   │   │       │   └── participants_screen.dart
│   │   │       └── widgets/
│   │   │
│   │   ├── assignment/
│   │   │   └── presentation/
│   │   │       ├── screens/
│   │   │       │   ├── assignment_list_screen.dart
│   │   │       │   ├── assignment_detail_screen.dart
│   │   │       │   ├── submission_screen.dart      # Student upload
│   │   │       │   └── grading_screen.dart           # Teacher grading
│   │   │       └── widgets/
│   │   │
│   │   ├── chat/
│   │   │   └── presentation/
│   │   │       ├── screens/
│   │   │       │   ├── chat_screen.dart        # (existing — refactor)
│   │   │       │   └── conversation_list_screen.dart
│   │   │       ├── providers/
│   │   │       │   └── chat_provider.dart
│   │   │       └── widgets/
│   │   │           ├── message_bubble.dart
│   │   │           ├── typing_indicator.dart
│   │   │           └── conversation_tile.dart
│   │   │
│   │   ├── notification/
│   │   │   └── presentation/
│   │   │       ├── screens/
│   │   │       │   └── notification_screen.dart
│   │   │       └── providers/
│   │   │           └── notification_provider.dart
│   │   │
│   │   └── organization/
│   │       └── presentation/
│   │           ├── screens/
│   │           │   ├── org_register_screen.dart
│   │           │   ├── org_admin_screen.dart
│   │           │   ├── invite_members_screen.dart
│   │           │   └── departments_screen.dart
│   │           └── widgets/
│   │
│   └── models/                   # Shared data models (existing)
│       ├── user.dart
│       ├── classroom.dart
│       └── post.dart
│
└── pubspec.yaml
```

---

## 4. API Contract: Flutter Screens ↔ Django Endpoints

### 4.1 Authentication

| Flutter Screen | HTTP Method | Django Endpoint | Request Body | Response |
|----------------|-------------|-----------------|--------------|----------|
| `login_screen.dart` | POST | `/api/v1/auth/login/` | `{email, password}` | `{access, refresh, user}` |
| `register_screen.dart` | POST | `/api/v1/auth/register/` | `{email, password, first_name, last_name, role}` | `{access, refresh, user}` |
| (auto) | POST | `/api/v1/auth/refresh/` | `{refresh}` | `{access}` |
| (auto) | POST | `/api/v1/auth/logout/` | `{refresh}` | `204` |
| `profile_screen.dart` | GET | `/api/v1/users/me/` | — | User profile |
| `profile_screen.dart` | PATCH | `/api/v1/users/me/` | `{avatar_url, first_name, ...}` | Updated user |

### 4.2 Classrooms

| Flutter Screen | HTTP Method | Django Endpoint | Request Body | Response |
|----------------|-------------|-----------------|--------------|----------|
| `dashboard_screen.dart` | GET | `/api/v1/classrooms/` | — | List of user's classrooms |
| `create_class_screen.dart` | POST | `/api/v1/classrooms/` | `{name, description}` | Created classroom with `code` |
| `join_class_screen.dart` | POST | `/api/v1/classrooms/join/` | `{code}` | Enrollment object |
| `classes_screen.dart` | GET | `/api/v1/classrooms/{id}/` | — | Classroom detail |
| `post_screen.dart` | GET | `/api/v1/classrooms/{id}/announcements/` | — | List of announcements |

### 4.3 Announcements

| Flutter Screen | HTTP Method | Django Endpoint | Request Body | Response |
|----------------|-------------|-----------------|--------------|----------|
| `post_screen.dart` | POST | `/api/v1/announcements/` | `{classroom_id, title, content}` | Created announcement |
| `post_screen.dart` | POST | `/api/v1/announcements/{id}/comments/` | `{content}` | Created comment |
| `post_screen.dart` | POST | `/api/v1/announcements/{id}/react/` | `{reaction_type}` | Reaction object |

### 4.4 Assignments

| Flutter Screen | HTTP Method | Django Endpoint | Request Body | Response |
|----------------|-------------|-----------------|--------------|----------|
| `assignments_tab.dart` | GET | `/api/v1/classrooms/{id}/assignments/` | — | List of assignments |
| (teacher) | POST | `/api/v1/assignments/` | `{classroom_id, title, description, max_points, deadline}` | Created assignment |
| `assignment_detail_screen.dart` | GET | `/api/v1/assignments/{id}/` | — | Assignment detail |
| `submission_screen.dart` | POST | `/api/v1/assignments/{id}/submit/` | `multipart/form-data` | Submission object |
| `grading_screen.dart` | GET | `/api/v1/assignments/{id}/submissions/` | — | List of submissions |
| `grading_screen.dart` | POST | `/api/v1/submissions/{id}/grade/` | `{points_awarded, feedback, status}` | Graded submission |

### 4.5 Chat

| Flutter Screen | HTTP Method | Django Endpoint | Request Body | Response |
|----------------|-------------|-----------------|--------------|----------|
| `conversation_list_screen.dart` | GET | `/api/v1/chat/conversations/` | — | List of conversations |
| `chat_screen.dart` | POST | `/api/v1/chat/conversations/` | `{type, name, participant_ids}` | Created conversation |
| `chat_screen.dart` | GET | `/api/v1/chat/conversations/{id}/messages/` | `?page=` | Paginated messages |
| `chat_screen.dart` | POST | `/api/v1/chat/conversations/{id}/messages/` | `{content, type, file}` | Created message |

### 4.6 Organizations

| Flutter Screen | HTTP Method | Django Endpoint | Request Body | Response |
|----------------|-------------|-----------------|--------------|----------|
| `org_register_screen.dart` | POST | `/api/v1/organizations/register/` | `{name, domain, logo_url}` | Created org + user promoted to ORG_ADMIN |
| `invite_members_screen.dart` | POST | `/api/v1/organizations/invite/` | `{email, role}` | Invitation sent |
| `departments_screen.dart` | GET | `/api/v1/organizations/{id}/departments/` | — | List of departments |
| `departments_screen.dart` | POST | `/api/v1/organizations/{id}/departments/` | `{name}` | Created department |

---

## 5. WebSocket Protocol

### 5.1 Connection

```
wss://api.alviteams.com/ws/stream/?token=<JWT_ACCESS_TOKEN>
```

### 5.2 Client → Server Actions

```json
// Send message
{
  "action": "send_message",
  "conversation_id": 87,
  "content": "Hello everyone!",
  "correlation_id": "uuid-123"
}

// Typing indicator
{
  "action": "typing_indicator",
  "conversation_id": 87,
  "is_typing": true
}

// Mark read
{
  "action": "mark_read",
  "conversation_id": 87,
  "message_id": 1009
}

// Presence heartbeat (every 30s)
{
  "action": "heartbeat"
}
```

### 5.3 Server → Client Events

```json
// New message
{
  "event": "new_message",
  "conversation_id": 87,
  "message": {
    "id": 1009,
    "sender_id": 210,
    "sender_name": "Alvi Arman",
    "content": "Hello everyone!",
    "type": "TEXT",
    "created_at": "2026-05-31T16:25:00Z"
  },
  "correlation_id": "uuid-123"
}

// Typing indicator
{
  "event": "user_typing",
  "conversation_id": 87,
  "user_id": 210,
  "is_typing": true
}

// Presence change
{
  "event": "presence_change",
  "user_id": 210,
  "status": "ONLINE"
}

// Notification
{
  "event": "notification",
  "notification": {
    "id": 55,
    "title": "New Assignment",
    "body": "A new assignment was posted in Advanced Software Engineering",
    "type": "NEW_ASSIGNMENT",
    "relative_link": "/classrooms/12/assignments/8"
  }
}
```

---

## 6. Database Schema (MySQL)

### 6.1 Core Tables

```sql
-- Organizations
CREATE TABLE organizations_organization (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(255) NOT NULL,
    domain VARCHAR(100) UNIQUE NOT NULL,
    logo_url VARCHAR(500),
    is_active BOOLEAN DEFAULT TRUE NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP NOT NULL
);

-- Departments
CREATE TABLE organizations_department (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    organization_id BIGINT NOT NULL,
    name VARCHAR(100) NOT NULL,
    FOREIGN KEY (organization_id) REFERENCES organizations_organization(id) ON DELETE CASCADE,
    UNIQUE KEY uq_dept_org (organization_id, name)
);

-- Academic Sessions
CREATE TABLE organizations_academicsession (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    organization_id BIGINT NOT NULL,
    name VARCHAR(50) NOT NULL,
    start_date DATE NOT NULL,
    end_date DATE NOT NULL,
    FOREIGN KEY (organization_id) REFERENCES organizations_organization(id) ON DELETE CASCADE,
    INDEX idx_session_dates (start_date, end_date)
);

-- Users (Custom User Model)
CREATE TABLE accounts_user (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    organization_id BIGINT,
    email VARCHAR(254) UNIQUE NOT NULL,
    username VARCHAR(150) UNIQUE NOT NULL,
    password VARCHAR(128) NOT NULL,
    role VARCHAR(20) NOT NULL, -- SUPER_ADMIN, ORG_ADMIN, TEACHER, STUDENT
    first_name VARCHAR(150) NOT NULL,
    last_name VARCHAR(150) NOT NULL,
    avatar_url VARCHAR(500),
    is_active BOOLEAN DEFAULT TRUE NOT NULL,
    is_staff BOOLEAN DEFAULT FALSE NOT NULL,
    date_joined TIMESTAMP DEFAULT CURRENT_TIMESTAMP NOT NULL,
    FOREIGN KEY (organization_id) REFERENCES organizations_organization(id) ON DELETE SET NULL,
    INDEX idx_user_role (role),
    INDEX idx_user_org (organization_id)
);

-- Classrooms
CREATE TABLE classrooms_classroom (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    organization_id BIGINT,
    department_id BIGINT,
    academic_session_id BIGINT,
    name VARCHAR(150) NOT NULL,
    description TEXT,
    code VARCHAR(10) UNIQUE NOT NULL,
    status VARCHAR(20) DEFAULT 'ACTIVE' NOT NULL, -- ACTIVE, ARCHIVED
    created_by_id BIGINT NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP NOT NULL,
    FOREIGN KEY (organization_id) REFERENCES organizations_organization(id) ON DELETE CASCADE,
    FOREIGN KEY (department_id) REFERENCES organizations_department(id) ON DELETE SET NULL,
    FOREIGN KEY (academic_session_id) REFERENCES organizations_academicsession(id) ON DELETE SET NULL,
    FOREIGN KEY (created_by_id) REFERENCES accounts_user(id),
    INDEX idx_classroom_code (code),
    INDEX idx_classroom_org (organization_id)
);

-- Enrollments
CREATE TABLE enrollments_enrollment (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    classroom_id BIGINT NOT NULL,
    user_id BIGINT NOT NULL,
    role VARCHAR(20) NOT NULL, -- TEACHER, STUDENT
    status VARCHAR(20) DEFAULT 'PENDING' NOT NULL, -- PENDING, APPROVED, REJECTED
    approved_by_id BIGINT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP NOT NULL,
    FOREIGN KEY (classroom_id) REFERENCES classrooms_classroom(id) ON DELETE CASCADE,
    FOREIGN KEY (user_id) REFERENCES accounts_user(id) ON DELETE CASCADE,
    FOREIGN KEY (approved_by_id) REFERENCES accounts_user(id) ON DELETE SET NULL,
    UNIQUE KEY uq_user_classroom (user_id, classroom_id),
    INDEX idx_enrollment_lookup (classroom_id, status),
    INDEX idx_enrollment_user_class (user_id, classroom_id)
);

-- Announcements
CREATE TABLE announcements_announcement (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    classroom_id BIGINT NOT NULL,
    author_id BIGINT NOT NULL,
    title VARCHAR(255) NOT NULL,
    content TEXT NOT NULL,
    scheduled_for TIMESTAMP NULL,
    pin_status BOOLEAN DEFAULT FALSE NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP NOT NULL,
    FOREIGN KEY (classroom_id) REFERENCES classrooms_classroom(id) ON DELETE CASCADE,
    FOREIGN KEY (author_id) REFERENCES accounts_user(id) ON DELETE CASCADE,
    INDEX idx_announcement_sort (classroom_id, pin_status DESC, created_at DESC)
);

-- Comments
CREATE TABLE announcements_comment (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    announcement_id BIGINT NOT NULL,
    author_id BIGINT NOT NULL,
    content TEXT NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP NOT NULL,
    FOREIGN KEY (announcement_id) REFERENCES announcements_announcement(id) ON DELETE CASCADE,
    FOREIGN KEY (author_id) REFERENCES accounts_user(id) ON DELETE CASCADE
);

-- Reactions
CREATE TABLE announcements_reaction (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    announcement_id BIGINT NOT NULL,
    user_id BIGINT NOT NULL,
    reaction_type VARCHAR(20) NOT NULL, -- LIKE, CELEBRATE, LOVE, CLAP
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP NOT NULL,
    FOREIGN KEY (announcement_id) REFERENCES announcements_announcement(id) ON DELETE CASCADE,
    FOREIGN KEY (user_id) REFERENCES accounts_user(id) ON DELETE CASCADE,
    UNIQUE KEY uq_reaction (announcement_id, user_id)
);

-- Assignments
CREATE TABLE assignments_assignment (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    classroom_id BIGINT NOT NULL,
    author_id BIGINT NOT NULL,
    title VARCHAR(255) NOT NULL,
    description TEXT NOT NULL,
    max_points INT NOT NULL DEFAULT 100,
    deadline TIMESTAMP NOT NULL,
    scheduled_for TIMESTAMP NULL,
    status VARCHAR(20) DEFAULT 'DRAFT' NOT NULL, -- DRAFT, PUBLISHED
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP NOT NULL,
    FOREIGN KEY (classroom_id) REFERENCES classrooms_classroom(id) ON DELETE CASCADE,
    FOREIGN KEY (author_id) REFERENCES accounts_user(id) ON DELETE CASCADE,
    INDEX idx_assignment_deadline (classroom_id, deadline)
);

-- Submissions
CREATE TABLE submissions_submission (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    assignment_id BIGINT NOT NULL,
    student_id BIGINT NOT NULL,
    status VARCHAR(20) DEFAULT 'SUBMITTED' NOT NULL, -- SUBMITTED, LATE, GRADED, REWORK
    submitted_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP NOT NULL,
    feedback TEXT,
    points_awarded INT,
    graded_by_id BIGINT,
    graded_at TIMESTAMP NULL,
    FOREIGN KEY (assignment_id) REFERENCES assignments_assignment(id) ON DELETE CASCADE,
    FOREIGN KEY (student_id) REFERENCES accounts_user(id) ON DELETE CASCADE,
    FOREIGN KEY (graded_by_id) REFERENCES accounts_user(id) ON DELETE SET NULL,
    UNIQUE KEY uq_student_assignment (student_id, assignment_id)
);

-- Submission Files
CREATE TABLE submissions_submissionfile (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    submission_id BIGINT NOT NULL,
    file_url VARCHAR(500) NOT NULL,
    file_name VARCHAR(255) NOT NULL,
    file_size INT NOT NULL,
    uploaded_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP NOT NULL,
    FOREIGN KEY (submission_id) REFERENCES submissions_submission(id) ON DELETE CASCADE
);

-- Resources
CREATE TABLE resources_resource (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    classroom_id BIGINT NOT NULL,
    name VARCHAR(255) NOT NULL,
    type VARCHAR(20) NOT NULL, -- FOLDER, FILE, LINK
    parent_id BIGINT,
    file_url VARCHAR(500),
    link_url VARCHAR(500),
    created_by_id BIGINT NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP NOT NULL,
    FOREIGN KEY (classroom_id) REFERENCES classrooms_classroom(id) ON DELETE CASCADE,
    FOREIGN KEY (parent_id) REFERENCES resources_resource(id) ON DELETE CASCADE,
    FOREIGN KEY (created_by_id) REFERENCES accounts_user(id) ON DELETE CASCADE
);

-- Conversations
CREATE TABLE chat_conversation (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    organization_id BIGINT,
    classroom_id BIGINT,
    type VARCHAR(20) NOT NULL, -- DIRECT, GROUP, CLASSROOM
    name VARCHAR(150),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP NOT NULL,
    FOREIGN KEY (organization_id) REFERENCES organizations_organization(id) ON DELETE CASCADE,
    FOREIGN KEY (classroom_id) REFERENCES classrooms_classroom(id) ON DELETE CASCADE,
    INDEX idx_conv_org (organization_id)
);

-- Conversation Members
CREATE TABLE chat_conversationmember (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    conversation_id BIGINT NOT NULL,
    user_id BIGINT NOT NULL,
    joined_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP NOT NULL,
    last_read_message_id BIGINT,
    FOREIGN KEY (conversation_id) REFERENCES chat_conversation(id) ON DELETE CASCADE,
    FOREIGN KEY (user_id) REFERENCES accounts_user(id) ON DELETE CASCADE,
    UNIQUE KEY uq_member_conv (conversation_id, user_id)
);

-- Messages
CREATE TABLE chat_message (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    conversation_id BIGINT NOT NULL,
    sender_id BIGINT NOT NULL,
    content TEXT,
    type VARCHAR(20) DEFAULT 'TEXT' NOT NULL, -- TEXT, FILE, SYSTEM
    file_url VARCHAR(500),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP NOT NULL,
    FOREIGN KEY (conversation_id) REFERENCES chat_conversation(id) ON DELETE CASCADE,
    FOREIGN KEY (sender_id) REFERENCES accounts_user(id) ON DELETE CASCADE,
    INDEX idx_msg_history (conversation_id, created_at DESC)
);

-- Notifications
CREATE TABLE notifications_notification (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    user_id BIGINT NOT NULL,
    title VARCHAR(150) NOT NULL,
    body TEXT NOT NULL,
    notification_type VARCHAR(50) NOT NULL,
    relative_link VARCHAR(255),
    is_read BOOLEAN DEFAULT FALSE NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP NOT NULL,
    FOREIGN KEY (user_id) REFERENCES accounts_user(id) ON DELETE CASCADE,
    INDEX idx_user_unread (user_id, is_read)
);

-- Audit Logs
CREATE TABLE common_auditlog (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    organization_id BIGINT,
    user_id BIGINT,
    action VARCHAR(255) NOT NULL,
    ip_address VARCHAR(45) NOT NULL,
    user_agent VARCHAR(500),
    timestamp TIMESTAMP DEFAULT CURRENT_TIMESTAMP NOT NULL,
    details JSON,
    FOREIGN KEY (organization_id) REFERENCES organizations_organization(id) ON DELETE SET NULL,
    FOREIGN KEY (user_id) REFERENCES accounts_user(id) ON DELETE SET NULL,
    INDEX idx_audit_time (timestamp)
);
```

---

## 7. Security Architecture

### 7.1 Authentication
- **JWT Access Token:** 15 minutes expiry
- **JWT Refresh Token:** 7 days expiry, stored in DB for blacklist support
- **Password Hashing:** PBKDF2SHA256 (Django default) or Argon2ID
- **Email Verification:** Required before full platform access

### 7.2 Authorization
- **Enrollment-first scoping:** Users only see classrooms they created or are approved enrolled in
- **Organization scoping:** Org admins only manage their own org data
- **Chat collaboration rule:** Users can DM only if they share an approved classroom or same organization
- **404 on out-of-scope:** Prevents metadata leakage

### 7.3 Rate Limiting
| Endpoint Type | Limit |
|--------------|-------|
| Auth (login/register) | 5 requests/minute per IP |
| General REST APIs | 100 requests/minute per user |
| WebSocket connections | 10 attempts/minute per IP |

### 7.4 File Upload Security
- Max file size: 50MB (enforced at Nginx)
- Allowed extensions: PDF, DOCX, PPTX, ZIP, PNG, JPG, MP4
- MIME-type validation via magic bytes
- Virus scanning via ClamAV (Celery task)

---

## 8. Development Phases

### Phase 1: Project Setup & Authentication (Week 1)
**Goal:** Bootstrap Django project, configure MySQL/Redis, implement JWT auth

**Backend Deliverables:**
- [ ] Django project scaffold with `core_project/`
- [ ] Docker Compose with MySQL, Redis, Django, Celery
- [ ] Custom User model (`accounts_user`)
- [ ] JWT authentication (`djangorestframework-simplejwt`)
- [ ] Endpoints: `POST /auth/register/`, `POST /auth/login/`, `POST /auth/refresh/`, `POST /auth/logout/`, `GET /users/me/`
- [ ] Email verification flow (mock in dev, SMTP in prod)

**Frontend Deliverables:**
- [ ] Migrate `ApiService` from `http` to **Dio** with interceptors
- [ ] Add JWT auto-refresh logic in Dio interceptor
- [ ] Connect `login_screen.dart` and `register_screen.dart` to new endpoints
- [ ] Store tokens securely using `flutter_secure_storage` (replace `shared_preferences`)

**Verification:**
```bash
curl -X POST http://localhost:8000/api/v1/auth/register/ \
  -H "Content-Type: application/json" \
  -d '{"email":"test@example.com","password":"testpass123","first_name":"Test","last_name":"User","role":"TEACHER"}'
```

---

### Phase 2: Organizations & Scoping (Week 2)
**Goal:** Self-service org registration, departments, academic sessions, access control helpers

**Backend Deliverables:**
- [ ] Organization model + self-registration endpoint (`POST /organizations/register/`)
- [ ] Department and AcademicSession models
- [ ] Invite/join organization flows
- [ ] `common/scoping.py` with `scope_classrooms()`, `users_can_collaborate()`
- [ ] `TenantMiddleware` for org context

**Frontend Deliverables:**
- [ ] Create `organization/` feature module
- [ ] Build `org_register_screen.dart`
- [ ] Build `departments_screen.dart`
- [ ] Add organization context to user profile

**Verification:**
- Register org → user becomes ORG_ADMIN
- Create departments under org
- Verify personal users can still create classrooms without org

---

### Phase 3: Classrooms & Enrollments (Week 3)
**Goal:** Classroom creation, join codes, enrollment workflow

**Backend Deliverables:**
- [ ] Classroom model with auto-generated join code
- [ ] `POST /classrooms/` (create), `GET /classrooms/` (list scoped)
- [ ] `POST /classrooms/join/` (join by code)
- [ ] Enrollment model with PENDING/APPROVED/REJECTED status
- [ ] Classroom detail endpoint with participant list

**Frontend Deliverables:**
- [ ] Connect `dashboard_screen.dart` to `GET /classrooms/`
- [ ] Connect `create_class_screen.dart` to `POST /classrooms/`
- [ ] Connect `join_class_screen.dart` to `POST /classrooms/join/`
- [ ] Add enrollment status indicators to class cards

**Verification:**
- Teacher creates class → gets 6-character code
- Student joins with code → enrollment created
- Teacher approves/rejects pending enrollments

---

### Phase 4: Announcements & Resources (Week 4)
**Goal:** Class feed with announcements, comments, reactions, file resources

**Backend Deliverables:**
- [ ] Announcement model with scheduling and pinning
- [ ] Comment model (threaded)
- [ ] Reaction model (LIKE, CELEBRATE, LOVE, CLAP)
- [ ] Resource model (folders, files, links)
- [ ] File upload via Django Storage API (local dev → S3/MinIO in prod)
- [ ] Endpoints: `/announcements/`, `/comments/`, `/reactions/`, `/resources/`

**Frontend Deliverables:**
- [ ] Refactor `post_screen.dart` to show full announcement feed
- [ ] Add comment threads with nested replies
- [ ] Add reaction buttons (emoji bar)
- [ ] Build `resources_tab.dart` with folder navigation
- [ ] Add file picker and upload progress

**Verification:**
- Teacher posts announcement → students see in feed
- Students comment and react
- File upload → appears in resources tab

---

### Phase 5: Assignments & Submissions (Week 5)
**Goal:** Assignment creation, student submissions, deadline tracking

**Backend Deliverables:**
- [ ] Assignment model with draft/published status
- [ ] Submission model with late auto-detection
- [ ] SubmissionFile model for attachments
- [ ] Endpoints: `/assignments/`, `/assignments/{id}/submit/`
- [ ] Celery task: Mark late submissions after deadline

**Frontend Deliverables:**
- [ ] Build `assignment_list_screen.dart`
- [ ] Build `assignment_detail_screen.dart`
- [ ] Build `submission_screen.dart` with file upload
- [ ] Show deadline countdown and late status

**Verification:**
- Teacher creates assignment with deadline
- Student submits before deadline → status SUBMITTED
- Student submits after deadline → status LATE (auto)

---

### Phase 6: Grading & Gradebook (Week 6)
**Goal:** Teacher grading interface, grade publishing, analytics

**Backend Deliverables:**
- [ ] Grade endpoint: `POST /submissions/{id}/grade/`
- [ ] Grade publishing workflow (draft → published)
- [ ] Classroom grade statistics (average, high, low)
- [ ] Student grade trend endpoint

**Frontend Deliverables:**
- [ ] Build `grading_screen.dart` for teachers
- [ ] Build student grade view with trend chart
- [ ] Add grade notification trigger

**Verification:**
- Teacher grades submission → student gets notification when published
- Grade analytics calculated correctly

---

### Phase 7: Real-time Chat (Week 7-8)
**Goal:** Django Channels, WebSocket multiplexing, presence, typing indicators

**Backend Deliverables:**
- [ ] Configure Django Channels with Redis channel layer
- [ ] `JWTAuthMiddleware` for WebSocket authentication
- [ ] Chat consumer with group routing (`user_{id}`, `chat_{conv_id}`)
- [ ] Message persistence with `chat_message` model
- [ ] Presence tracking in Redis
- [ ] Typing indicator broadcast
- [ ] Conversation creation and member management

**Frontend Deliverables:**
- [ ] Build `WebSocketService` with auto-reconnection
- [ ] Refactor `chat_screen.dart` with real message data
- [ ] Add typing indicator UI
- [ ] Add online/offline status badges
- [ ] Build `conversation_list_screen.dart`

**Verification:**
- Two users connect → both see ONLINE status
- User A sends message → User B receives in real-time
- Typing indicator appears/disappears correctly

---

### Phase 8: Notifications (Week 9)
**Goal:** In-app and push notifications for all trigger events

**Backend Deliverables:**
- [ ] Notification model
- [ ] Notification dispatcher (Channels + Celery)
- [ ] Trigger points: new assignment, grade published, new message, enrollment request
- [ ] Mark as read endpoint
- [ ] Unread count endpoint

**Frontend Deliverables:**
- [ ] Build `notification_screen.dart`
- [ ] Add notification badge to bottom nav
- [ ] Handle notification deep-linking
- [ ] Add push notification support (Firebase Cloud Messaging)

**Verification:**
- Teacher posts assignment → all students get notification
- Grade published → student gets notification
- Notification badge updates in real-time

---

### Phase 9: Calendar & Scheduling (Week 10)
**Goal:** Unified calendar with assignments, events, and meetings

**Backend Deliverables:**
- [ ] Event model (class meetings, org events)
- [ ] Calendar endpoint aggregating assignments + events
- [ ] Optional: External video link support (Google Meet, Zoom)

**Frontend Deliverables:**
- [ ] Build calendar view (month/week/day)
- [ ] Show assignment deadlines as events
- [ ] Add event creation for teachers

**Verification:**
- Calendar shows all relevant deadlines and events
- Events clickable to navigate to detail

---

### Phase 10: Testing & Polish (Week 11-12)
**Goal:** Comprehensive testing, bug fixes, performance optimization

**Backend Deliverables:**
- [ ] Unit tests for all models and views (pytest-django)
- [ ] WebSocket load testing
- [ ] API load testing (locust)
- [ ] Security audit (dependency check, SQL injection test)

**Frontend Deliverables:**
- [ ] Widget tests for all screens
- [ ] Integration tests for auth flow
- [ ] Integration tests for classroom → assignment → submission → grade flow
- [ ] Integration tests for chat flow

**DevOps Deliverables:**
- [ ] Production Docker configuration
- [ ] Nginx config with SSL
- [ ] GitHub Actions CI/CD pipeline
- [ ] AWS deployment guide (ECS or EC2)

**Verification:**
- Run `python manage.py test` → all pass
- Run `flutter test` → all pass
- E2E test: Personal-only scenario
- E2E test: Org + mixed scenario

---

## 9. Docker Compose (Development)

```yaml
version: '3.8'

services:
  db:
    image: mysql:8.0
    container_name: alvi_teams_db
    environment:
      MYSQL_DATABASE: alvi_teams
      MYSQL_ROOT_PASSWORD: root_password_secure
      MYSQL_USER: alvi_teams_user
      MYSQL_PASSWORD: alvi_teams_pass
    ports:
      - "3306:3306"
    volumes:
      - mysql_data:/var/lib/mysql
    healthcheck:
      test: ["CMD", "mysqladmin", "ping", "-h", "localhost"]
      timeout: 20s
      retries: 10

  redis:
    image: redis:7-alpine
    container_name: alvi_teams_redis
    ports:
      - "6379:6379"

  backend:
    build: ./alvi_teams_backend
    container_name: alvi_teams_backend
    command: >
      sh -c "python manage.py migrate &&
             python manage.py runserver 0.0.0.0:8000"
    volumes:
      - ./alvi_teams_backend:/app
      - media_files:/app/media
    ports:
      - "8000:8000"
    environment:
      - DEBUG=True
      - DB_HOST=db
      - DB_NAME=alvi_teams
      - DB_USER=alvi_teams_user
      - DB_PASSWORD=alvi_teams_pass
      - REDIS_HOST=redis
      - SECRET_KEY=dev-secret-key-change-in-production
    depends_on:
      db:
        condition: service_healthy
      redis:
        condition: service_started

  daphne:
    build: ./alvi_teams_backend
    container_name: alvi_teams_daphne
    command: daphne -b 0.0.0.0 -p 8001 core_project.asgi:application
    volumes:
      - ./alvi_teams_backend:/app
      - media_files:/app/media
    ports:
      - "8001:8001"
    environment:
      - DEBUG=True
      - DB_HOST=db
      - DB_NAME=alvi_teams
      - DB_USER=alvi_teams_user
      - DB_PASSWORD=alvi_teams_pass
      - REDIS_HOST=redis
      - SECRET_KEY=dev-secret-key-change-in-production
    depends_on:
      db:
        condition: service_healthy
      redis:
        condition: service_started

  celery:
    build: ./alvi_teams_backend
    container_name: alvi_teams_celery
    command: celery -A core_project worker --loglevel=info
    volumes:
      - ./alvi_teams_backend:/app
      - media_files:/app/media
    environment:
      - DEBUG=True
      - DB_HOST=db
      - DB_NAME=alvi_teams
      - DB_USER=alvi_teams_user
      - DB_PASSWORD=alvi_teams_pass
      - REDIS_HOST=redis
      - SECRET_KEY=dev-secret-key-change-in-production
    depends_on:
      db:
        condition: service_healthy
      redis:
        condition: service_started

  nginx:
    image: nginx:alpine
    container_name: alvi_teams_nginx
    ports:
      - "80:80"
      - "443:443"
    volumes:
      - ./nginx/nginx.conf:/etc/nginx/nginx.conf:ro
      - media_files:/var/www/media:ro
    depends_on:
      - backend
      - daphne

volumes:
  mysql_data:
  media_files:
```

---

## 10. Environment Variables

### Backend `.env`

```env
# Django
DEBUG=True
SECRET_KEY=your-secret-key-here
ALLOWED_HOSTS=localhost,127.0.0.1,api.alviteams.com

# Database
DB_ENGINE=django.db.backends.mysql
DB_NAME=alvi_teams
DB_USER=alvi_teams_user
DB_PASSWORD=your-db-password
DB_HOST=db
DB_PORT=3306

# Redis
REDIS_HOST=redis
REDIS_PORT=6379
REDIS_DB=0

# JWT
ACCESS_TOKEN_LIFETIME=15
REFRESH_TOKEN_LIFETIME=10080

# Email (SMTP)
EMAIL_BACKEND=django.core.mail.backends.smtp.EmailBackend
EMAIL_HOST=smtp.gmail.com
EMAIL_PORT=587
EMAIL_USE_TLS=True
EMAIL_HOST_USER=your-email@gmail.com
EMAIL_HOST_PASSWORD=your-app-password

# File Storage
DEFAULT_FILE_STORAGE=django.core.files.storage.FileSystemStorage
MEDIA_URL=/media/
MEDIA_ROOT=/app/media
# For production:
# DEFAULT_FILE_STORAGE=storages.backends.s3boto3.S3Boto3Storage
# AWS_ACCESS_KEY_ID=...
# AWS_SECRET_ACCESS_KEY=...
# AWS_STORAGE_BUCKET_NAME=...

# Celery
CELERY_BROKER_URL=redis://redis:6379/0
CELERY_RESULT_BACKEND=redis://redis:6379/0
```

### Frontend `.env`

```dart
// lib/core/constants.dart
const String baseUrl = 'http://localhost:8000/api/v1';
const String wsUrl = 'ws://localhost:8001/ws/stream/';
const int apiTimeoutSeconds = 30;
```

---

## 11. Key Implementation Decisions

| Decision | Choice | Rationale |
|----------|--------|-----------|
| **Database Isolation** | Shared DB, shared schema with nullable `organization_id` | Simpler ops, personal-first design |
| **WebSocket Strategy** | Single multiplexed connection `/ws/stream/` | Reduces battery/data usage on mobile |
| **Auth for WebSockets** | Query param token fallback | Browser WebSocket API doesn't support custom headers |
| **File Storage** | Django Storage API abstraction | Switch local → S3/MinIO without code changes |
| **Frontend State** | Riverpod (migrate from setState) | Better testability, declarative UI |
| **HTTP Client** | Dio (migrate from `http` package) | Interceptors, auto-retry, file upload progress |
| **Token Storage** | `flutter_secure_storage` | iOS Keychain + Android Keystore |
| **Navigation** | `go_router` | Deep linking, URL-based routing |

---

## 12. Migration Plan for Existing Flutter Code

The existing `virtual_room/` Flutter project needs these upgrades to align with the backend:

### 12.1 Immediate Changes (Phase 1)
1. **Replace `http` with `dio`:**
   - Add `dio: ^5.4.0` and `flutter_secure_storage: ^9.0.0` to `pubspec.yaml`
   - Rewrite `ApiService` with Dio interceptors for JWT injection and auto-refresh

2. **Replace `shared_preferences` with `flutter_secure_storage`:**
   - Tokens must not be stored in plain text

3. **Add `go_router`:**
   - Replace `MaterialPageRoute` navigation
   - Enable deep linking for notifications

### 12.2 Architecture Migration (Phase 8)
1. **Migrate to Riverpod:**
   - Replace `setState` in screens with `StateNotifier` / `AsyncNotifier`
   - Create feature-based provider folders

2. **Add WebSocket Service:**
   - Create `WebSocketService` singleton
   - Auto-reconnect with exponential backoff
   - Route events to appropriate providers

### 12.3 New Screens to Build
- `class_detail_screen.dart` (tabs: Announcements, Assignments, Resources, Participants)
- `assignment_list_screen.dart`
- `assignment_detail_screen.dart`
- `submission_screen.dart`
- `grading_screen.dart`
- `conversation_list_screen.dart`
- `notification_screen.dart`
- `org_register_screen.dart`
- `org_admin_screen.dart`

---

## 13. Testing Strategy

### 13.1 Backend Tests
```bash
# Run all tests
python manage.py test

# Run specific app tests
python manage.py test accounts
python manage.py test chat

# Coverage
pytest --cov=. --cov-report=html
```

### 13.2 Frontend Tests
```bash
# Run all widget tests
flutter test

# Run integration tests
flutter test integration_test/app_test.dart

# Integration test scenarios:
# 1. Auth flow: register → login → logout
# 2. Classroom flow: create → join → post announcement
# 3. Assignment flow: create → submit → grade
# 4. Chat flow: create conversation → send messages → receive in real-time
```

### 13.3 Load Testing
```bash
# WebSocket load test
locust -f load_tests/ws_load_test.py

# API load test
locust -f load_tests/api_load_test.py
```

---

## 14. Deployment Checklist

### 14.1 Production Setup
- [ ] Use strong `SECRET_KEY` (not default)
- [ ] Set `DEBUG=False`
- [ ] Configure `ALLOWED_HOSTS` with production domain
- [ ] Set up SSL certificates (Let's Encrypt)
- [ ] Configure AWS S3 or MinIO for file storage
- [ ] Set up SMTP for transactional emails
- [ ] Configure log aggregation (CloudWatch or similar)
- [ ] Set up monitoring (Sentry for error tracking)
- [ ] Configure backup strategy for MySQL

### 14.2 CI/CD Pipeline (GitHub Actions)
```yaml
# .github/workflows/ci.yml
name: CI/CD
on: [push, pull_request]
jobs:
  backend-tests:
    runs-on: ubuntu-latest
    services:
      mysql:
        image: mysql:8.0
        env:
          MYSQL_ROOT_PASSWORD: root
          MYSQL_DATABASE: test_alvi_teams
      redis:
        image: redis:7-alpine
    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-python@v5
        with:
          python-version: '3.11'
      - run: pip install -r requirements.txt
      - run: python manage.py test

  frontend-tests:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: subosito/flutter-action@v2
        with:
          flutter-version: '3.19.0'
      - run: flutter pub get
      - run: flutter test

  deploy:
    needs: [backend-tests, frontend-tests]
    runs-on: ubuntu-latest
    if: github.ref == 'refs/heads/main'
    steps:
      - uses: actions/checkout@v4
      - name: Build and push Docker images
        run: |
          docker build -t alvi-teams-backend ./alvi_teams_backend
          docker push $ECR_REGISTRY/alvi-teams-backend:latest
```

---

## 15. Success Metrics

| Metric | Target | Measurement |
|--------|--------|-------------|
| API Response Time (p95) | < 200ms | Django Silk / New Relic |
| WebSocket Latency (p95) | < 100ms | Custom ping/pong |
| Concurrent Users | 10,000+ | Load testing with Locust |
| Uptime | 99.9% | Uptime monitoring |
| Test Coverage (Backend) | > 80% | pytest-cov |
| Test Coverage (Frontend) | > 70% | flutter test --coverage |
| Flutter Build | iOS, Android, Web, macOS | CI matrix |

---

## 16. Appendix: Quick Start Commands

### Start Development Environment
```bash
# 1. Clone and navigate
cd /Users/alviarman/ALVI/projects/main_backend

# 2. Start backend services
cd alvi_teams_backend
docker-compose up -d

# 3. Run migrations
docker-compose exec backend python manage.py migrate

# 4. Create superuser
docker-compose exec backend python manage.py createsuperuser

# 5. Start Flutter frontend
cd ../virtual_room
flutter pub get
flutter run -d chrome        # Web
flutter run                  # Default device
```

### Useful Django Commands
```bash
# Create new app
python manage.py startapp <app_name>

# Generate migrations
python manage.py makemigrations

# Run migrations
python manage.py migrate

# Django shell
python manage.py shell

# Check for issues
python manage.py check
```

### Useful Flutter Commands
```bash
# Run with hot reload
flutter run

# Build for production
flutter build web
flutter build apk --release
flutter build ios --release

# Analyze code
flutter analyze

# Format code
flutter format .

# Generate code (if using build_runner)
flutter pub run build_runner build
```

---

*This plan bridges the existing `virtual_room` Flutter frontend with a production-ready Django backend. Execute phases sequentially. Each phase builds on the previous. Do not skip phases.*
