---

name: Full Backend Frontend Wire
overview: Migrate the Flutter app to Riverpod + go_router + feature repositories, then wire every Django `/api/v1/` endpoint and multiplex all real-time traffic through the existing single `/ws/stream/` connection with an event router keyed on backend `event` fields.
todos:

- id: phase0-shell
content: Add flutter_riverpod + go_router + file_picker; ProviderScope; go_router with 5-tab shell; fix AuthGate to use getMe()
status: pending
- id: phase1-repos
content: Create feature repositories + models for all 11 backend domains; multipart for submit/resource upload
status: pending
- id: phase2-ws-hub
content: WsEventDispatcher on `event` key; Riverpod providers for notification/chat/presence; WS send helpers
status: pending
- id: phase3-auth-profile
content: Riverpod authController; profile from /users/me/; register→home; sidebar logout
status: pending
- id: phase4-class-hub
content: "ClassDetailScreen with tabs: announcements (comments/react), resources, participants, grades"
status: pending
- id: phase5-assignments
content: Assignment list/detail, student submit, teacher grade screens wired to submissions API
status: pending
- id: phase6-chat
content: Conversation list + thread; REST history + WS send/typing/read; replace mocked chat_screen
status: pending
- id: phase7-notifications
content: "Activity tab: notifications list, unread badge, mark read, WS live updates"
status: pending
- id: phase8-calendar
content: Calendar aggregate + events CRUD screen
status: pending
- id: phase9-orgs
content: Role-gated org register, invite, departments, sessions, join-organization
status: pending
- id: phase10-polish
content: Update INTEGRATION.md; integration tests; manual web/Android matrix
status: pending
isProject: false

---

# Full Backend ↔ Frontend Integration Plan

## Current state


| Layer       | Status                                                                                                                                                                              |
| ----------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **Backend** | Complete REST + WS surface across 11 feature apps (`[alvi_teams_backend/core_project/urls.py](alvi_teams_backend/core_project/urls.py)`)                                            |
| **Flutter** | Thin client: auth, classroom list/create/join, announcements only (`[virtual_room/lib/services/api_service.dart](virtual_room/lib/services/api_service.dart)`)                      |
| **WS**      | Connects + heartbeat; no listeners (`[virtual_room/lib/core/network/websocket_service.dart](virtual_room/lib/core/network/websocket_service.dart)`)                                 |
| **Gaps**    | ~35 REST endpoints unused; Chat/Activity/Profile mocked; mobile nav cannot reach Chat (4 tabs vs 5 screens in `[main_screen.dart](virtual_room/lib/screens/home/main_screen.dart)`) |


You chose **architecture-first (Riverpod + repositories + go_router)** plus **unified WS multiplexing** (one connection, route by `event`).

---

## Target architecture

```mermaid
flowchart TB
  subgraph ui [UI Layer]
    Screens[Screens via go_router]
  end
  subgraph state [State Layer]
    RP[Riverpod AsyncNotifiers]
  end
  subgraph data [Data Layer]
    Repos[Feature Repositories]
    Api[Dio ApiClient]
    WS[WebSocketService singleton]
  end
  subgraph realtime [WS Event Router]
    Hub[WsEventDispatcher]
    ChatN[chatEventsProvider]
    NotifN[notificationEventsProvider]
    PresenceN[presenceProvider]
  end
  Screens --> RP
  RP --> Repos
  Repos --> Api
  Repos --> WS
  WS --> Hub
  Hub --> ChatN
  Hub --> NotifN
  Hub --> PresenceN
  Api --> Django["Django /api/v1/"]
  WS --> Daphne["ws/stream/"]
```



**Backend WS contract** (`[chat/consumers.py](alvi_teams_backend/chat/consumers.py)`) — all payloads use top-level `"event"`:


| `event`           | Source                                                                      | Flutter handler                              |
| ----------------- | --------------------------------------------------------------------------- | -------------------------------------------- |
| `heartbeat_ack`   | heartbeat                                                                   | ignore / connection health                   |
| `presence_change` | connect/disconnect                                                          | presence map for chat list                   |
| `new_message`     | `send_message`                                                              | append to active conversation + refresh list |
| `user_typing`     | `typing_indicator`                                                          | typing state per conversation                |
| `notification`    | `[notifications/services.py](alvi_teams_backend/notifications/services.py)` | prepend to notifications + bump unread       |


**Client WS actions:** `heartbeat`, `send_message`, `typing_indicator`, `mark_read` (same file).

---

## Phase 0 — Dependencies and app shell

**pubspec** (`[virtual_room/pubspec.yaml](virtual_room/pubspec.yaml)`):

- Add: `flutter_riverpod`, `go_router`, `intl` (dates), `file_picker` + `mime` (submissions/resources)
- Remove unused `provider` or keep only if needed during migration (prefer Riverpod only)

**New layout** under `virtual_room/lib/`:

```
core/config/          # existing app_config
core/network/         # dio_client, api_exception, websocket_service
core/router/          # app_router.dart, routes.dart
features/<feature>/   # data/, providers/, presentation/
```

**Bootstrap** (`[main.dart](virtual_room/lib/main.dart)`):

- Wrap app in `ProviderScope`
- Replace `MaterialApp(home: AuthGate)` with `MaterialApp.router(routerConfig: goRouter)`
- **Session gate:** `GET /users/me/` via `authRepository` — do **not** treat WS failure as logout (REST session can remain valid; WS reconnects in background)
- After login/register: save tokens → `getMe()` → `WebSocketService.connect()`

**Navigation** (`[go_router](virtual_room/lib/core/router/app_router.dart)`):

- Public: `/login`, `/register`
- Shell (bottom nav / sidebar): `/`, `/classes`, `/activity`, `/chat`, `/profile`
- Nested: `/class/:id` (tabbed detail), `/class/:id/assignments/:assignmentId`, `/chat/:conversationId`, `/org/register`, `/org/admin` (role-gated)
- Fix mobile: **5** `CurvedNavigationBar` items matching Chat tab

---

## Phase 1 — Data layer (all REST endpoints)

Extend Dio wrapper into **feature repositories** (keep thin JSON parsing in models). Map 1:1 to backend routes from exploration summary.


| Repository               | Key methods                                                | Backend paths                                               |
| ------------------------ | ---------------------------------------------------------- | ----------------------------------------------------------- |
| `AuthRepository`         | login, register, logout, getMe, updateMe, joinOrganization | `/auth/*`, `/users/me/`                                     |
| `ClassroomRepository`    | list, create, detail, join, enrollments, approve           | `/classrooms/*`                                             |
| `AnnouncementRepository` | listByClass, create, comment, react/remove                 | `/classrooms/{id}/announcements/`, `/announcements/*`       |
| `AssignmentRepository`   | listByClass, create, detail                                | `/classrooms/{id}/assignments/`, `/assignments/`            |
| `SubmissionRepository`   | submit (multipart), listByAssignment, grade                | `/assignments/{id}/submit/`, `/submissions/{id}/grade/`     |
| `GradeRepository`        | classStats, myTrend                                        | `/classrooms/{id}/grades/stats/`, `/users/me/grades/trend/` |
| `ResourceRepository`     | list, upload (multipart)                                   | `/classrooms/{id}/resources/`                               |
| `ChatRepository`         | conversations, messages (REST fallback/history)            | `/chat/conversations/*`                                     |
| `NotificationRepository` | list, unreadCount, markRead                                | `/notifications/*`                                          |
| `CalendarRepository`     | events, aggregate                                          | `/events/`, `/calendar/`                                    |
| `OrganizationRepository` | register, invite, departments, sessions                    | `/organizations/*`                                          |


**Models** (align with serializers):

- Extend `[user.dart](virtual_room/lib/models/user.dart)`: `role`, `avatar_url`, `organization_id`
- Add: `assignment`, `submission`, `resource`, `conversation`, `message`, `notification`, `event`, `enrollment`, `organization`, `department`, `comment`, `reaction`
- Update `[post.dart](virtual_room/lib/models/post.dart)`: `created_at`, counts, support comments UI

**Multipart:** use `FormData` + `MultipartFile` for assignment submit (`file` / `files`) and resource upload.

**Pagination:** repositories unwrap `results` (same as current `_unwrapList`).

---

## Phase 2 — Unified WebSocket hub (Riverpod)

Refactor `[websocket_service.dart](virtual_room/lib/core/network/websocket_service.dart)`:

1. Parse incoming JSON; read `event` string.
2. `WsEventDispatcher` switches on `event` and notifies typed streams / Riverpod listeners.
3. Expose `sendMessage`, `sendTyping`, `markRead` helpers wrapping `send({action: ...})`.

**Providers:**

- `wsConnectionProvider` — connection state
- `wsNotificationStreamProvider` — on `notification`, invalidate `notificationsProvider` + increment unread
- `wsChatStreamProvider` — on `new_message` / `user_typing`, update active conversation state
- `wsPresenceProvider` — map `user_id` → ONLINE/OFFLINE

**Chat strategy:** prefer WS `send_message` for live send; use REST `POST .../messages/` for initial history load and offline retry if WS send returns no ack (optional correlation_id in payload).

---

## Phase 3 — Auth, profile, and global shell


| Screen           | Work                                                                             |
| ---------------- | -------------------------------------------------------------------------------- |
| Login / Register | Riverpod `authController`; register → auto-route home (not forced re-login)      |
| Profile          | `getMe` / `PATCH users/me`; avatar URL from API; working logout + sidebar logout |
| Auth gate        | Token + `getMe()` only                                                           |


**Role awareness:** `currentUserProvider` exposes `User.role` — gate teacher-only actions (`IsTeacher` backend: assignments create, grade, enrollment approve).

---

## Phase 4 — Classroom hub (central UX)

Replace “tap class → only PostScreen” with `**ClassDetailScreen`** (tabs):

```mermaid
flowchart LR
  ClassDetail --> Announcements
  ClassDetail --> Assignments
  ClassDetail --> Resources
  ClassDetail --> Participants
  ClassDetail --> Grades
```




| Tab           | REST                      | UI notes                                                                                                |
| ------------- | ------------------------- | ------------------------------------------------------------------------------------------------------- |
| Announcements | existing + comments/react | Wire like/comment/share buttons in `[post_screen.dart](virtual_room/lib/screens/home/post_screen.dart)` |
| Assignments   | list + detail             | Teacher: create; Student: submit files                                                                  |
| Resources     | list + upload             | File picker                                                                                             |
| Participants  | enrollments + approve     | Teacher only; approve/reject                                                                            |
| Grades        | classroom stats           | Teacher analytics; link to student trend on profile                                                     |


Entry: from `[classes_screen.dart](virtual_room/lib/screens/home/classes_screen.dart)` → `context.push('/class/${id}')`.

**Dashboard** (`[dashboard_screen.dart](virtual_room/lib/screens/home/dashboard_screen.dart)`): replace static activity with recent notifications + upcoming calendar slice (`GET /calendar/?start=&end=`).

---

## Phase 5 — Assignments and submissions

New screens (per `[comprehensive_implementation_plan.md](comprehensive_implementation_plan.md)` §12.3):

- `AssignmentListScreen` (tab inside class)
- `AssignmentDetailScreen` — description, deadline, max_points, status
- `SubmissionScreen` (student) — multipart upload
- `GradingScreen` (teacher) — list submissions, `POST /submissions/{id}/grade/`

Invalidate assignment/grade providers after grade publish; WS `notification` will also fire.

---

## Phase 6 — Chat (REST + WS)

Replace mocked `[chat_screen.dart](virtual_room/lib/screens/home/chat_screen.dart)`:

- Conversation list from `GET /chat/conversations/`
- Thread screen: load messages REST; send via WS; listen for `new_message`, `user_typing`
- `mark_read` on open thread
- Create conversation UI (direct: pick participant; group: name + ids) — respect backend collaboration rules

Deep link: `/chat/:conversationId` from notification `relative_link` parsing (simple path matcher).

---

## Phase 7 — Notifications and activity

Wire `[activity_screen.dart](virtual_room/lib/screens/home/activity_screen.dart)`:

- `notificationsProvider` (paginated list)
- `unreadCountProvider` + badge on Activity tab
- `POST /notifications/{id}/read/` on tap
- WS `notification` event → auto-refresh list

Optional: navigate using `relative_link` from payload.

---

## Phase 8 — Calendar and events

New **Calendar** entry (profile submenu or dashboard card):

- `GET /calendar/?start=&end=` for unified view (assignments + events)
- `POST /events/` create personal/org events
- List from `GET /events/`

---

## Phase 9 — Organizations (org admin / join)

Role-gated screens:

- **Any user:** `POST /users/me/join-organization/` (domain join) from profile
- **Org admin:** `POST /organizations/register/`, invite, department/session CRUD via nested ViewSet paths
- **Super admin only:** `POST /organizations/` — hide unless `role == SUPER_ADMIN`

Most personal teachers/students skip these screens; routes exist but menu items are conditional.

---

## Phase 10 — Polish, integration doc, tests

- Update `[INTEGRATION.md](INTEGRATION.md)` with full endpoint ↔ repository ↔ route table
- Replace stale widget test; add 2–3 integration tests: auth flow, class + announcement, assignment submit (teacher grade optional)
- Manual test matrix: web + Android emulator hosts from `[app_config.dart](virtual_room/lib/core/config/app_config.dart)`

---

## Implementation order (recommended)

```mermaid
gantt
  title Integration phases
  dateFormat YYYY-MM-DD
  section Foundation
  Phase0_Shell           :p0, 2026-06-04, 2d
  Phase1_Repos           :p1, after p0, 3d
  Phase2_WS_Hub          :p2, after p1, 2d
  section Features
  Phase3_Auth_Profile    :p3, after p2, 1d
  Phase4_ClassHub        :p4, after p3, 3d
  Phase5_Assignments     :p5, after p4, 3d
  Phase6_Chat            :p6, after p2, 3d
  Phase7_Notifications   :p7, after p2, 2d
  Phase8_Calendar        :p8, after p4, 2d
  Phase9_Orgs            :p9, after p3, 2d
  section Done
  Phase10_Polish         :p10, after p5, 2d
```



Phases 6–7 can run parallel after Phase 2; Phase 4 is the critical path for classroom UX.

---

## Key fixes (non-negotiable)

1. **AuthGate:** validate with `getMe()`, not WS connect success.
2. **Register:** navigate to home when tokens returned.
3. **Mobile nav:** 5 tabs or remove Chat from `IndexedStack` until wired.
4. **WS:** single connection; never open per-feature sockets.
5. **Teacher vs student:** hide create/grade/approve UI when `role == STUDENT`.
6. **Errors:** surface `ApiException` via Riverpod `AsyncValue.error` + SnackBar pattern already used in PostScreen.

---

## Files to touch most


| Action | Paths                                                                                                                                                                                                                                                                                                        |
| ------ | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| Modify | `[main.dart](virtual_room/lib/main.dart)`, `[api_service.dart](virtual_room/lib/services/api_service.dart)` → split into repos, `[websocket_service.dart](virtual_room/lib/core/network/websocket_service.dart)`, all `[screens/home/*](virtual_room/lib/screens/home/)`, `[INTEGRATION.md](INTEGRATION.md)` |
| Add    | `lib/core/router/`, `lib/features/*/`, ~15 model files, ~10 repository files, ~10 provider files, 8+ new screens                                                                                                                                                                                             |
| Keep   | `[dio_client.dart](virtual_room/lib/core/network/dio_client.dart)`, `[app_config.dart](virtual_room/lib/core/config/app_config.dart)`                                                                                                                                                                        |


No backend changes required unless integration testing reveals serializer field mismatches (verify `classroom_id` on create payloads matches backend expectations).