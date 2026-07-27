# Alvi Teams Backend

Django + DRF + Channels backend for the Alvi Teams educational collaboration platform.

## Quick start

```bash
cd teams_backend
python -m venv .venv && source .venv/bin/activate
pip install -r requirements.txt
cp .env.example .env
python manage.py migrate
python manage.py runserver
```

With Docker (MySQL + Redis + Celery + Daphne):

```bash
docker compose up --build
```

- REST API: http://localhost:8000/api/v1/
- WebSocket: ws://localhost:8001/ws/stream/?token=&lt;JWT&gt;

## Tests

```bash
pytest
python test_e2e_scenario.py --personal
```

## Apps

| App | Purpose |
|-----|---------|
| accounts | JWT auth, custom User |
| organizations | Org self-register, departments, invites |
| classrooms | Class creation, join codes |
| enrollments | Approval workflow |
| announcements | Feed, comments, reactions |
| assignments / submissions / grades | LMS workflow |
| resources | File/folder storage |
| chat | REST + multiplexed WebSocket |
| notifications | In-app + WS push |
| calendar_app | Events + deadline aggregation |


# Build the backend image
sudo docker build -t alviarman455/alvi_teams:backend .

# Push to Docker Hub
sudo docker push alviarman455/alvi_teams:backend


# Build the frontend image
sudo docker build -t alviarman455/alvi_teams:frontend .

# Push to Docker Hub
sudo docker push alviarman455/alvi_teams:frontend

