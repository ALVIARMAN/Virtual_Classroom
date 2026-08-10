import jwt
import requests
from django.conf import settings
from rest_framework.exceptions import AuthenticationFailed

def verify_supabase_token(token):
    """
    Verifies a JWT token issued by Supabase using their JWKS (Public Keys).
    This handles modern ECC (P-256) algorithms.
    """
    supabase_url = getattr(settings, 'SUPABASE_URL', '').rstrip('/')
    if not supabase_url:
        raise AuthenticationFailed("SUPABASE_URL is not configured.")

    try:
        # 1. Fetch Supabase Public Keys (JWKS)
        jwks_url = f"{supabase_url}/auth/v1/jwks"
        jwks_client = jwt.PyJWKClient(jwks_url)
        signing_key = jwks_client.get_signing_key_from_jwt(token)

        # 2. Decode and Verify
        payload = jwt.decode(
            token,
            signing_key.key,
            algorithms=["RS256", "ES256", "HS256"], # Support multiple algorithms
            options={"verify_aud": False}
        )
        return payload
    except Exception as e:
        raise AuthenticationFailed(f"Token verification failed: {str(e)}")
