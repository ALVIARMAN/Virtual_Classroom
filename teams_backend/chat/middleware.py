from urllib.parse import parse_qs

from channels.db import database_sync_to_async
from django.contrib.auth import get_user_model
from django.contrib.auth.models import AnonymousUser
from rest_framework_simplejwt.tokens import AccessToken

User = get_user_model()


@database_sync_to_async
def get_user_from_token(token):
    try:
        access = AccessToken(token)
        return User.objects.get(pk=access['user_id'])
    except Exception:
        return AnonymousUser()


class JWTAuthMiddleware:
    def __init__(self, inner):
        self.inner = inner

    async def __call__(self, scope, receive, send):
        scope['user'] = AnonymousUser()
        query_string = scope.get('query_string', b'').decode()
        params = parse_qs(query_string)
        token = None
        if 'token' in params:
            token = params['token'][0]
        headers = dict(scope.get('headers', []))
        subprotocol = headers.get(b'sec-websocket-protocol', b'').decode()
        if subprotocol and not token:
            parts = [p.strip() for p in subprotocol.split(',')]
            if len(parts) >= 2 and parts[0] == 'access_token':
                token = parts[1]
        if token:
            scope['user'] = await get_user_from_token(token)
        return await self.inner(scope, receive, send)
