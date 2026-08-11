import jwt
from django.conf import settings
from rest_framework.exceptions import AuthenticationFailed

def verify_supabase_token(token):
    """
    Verifies a JWT token issued by Supabase using the specified JWKS URL
    or the Legacy JWT Secret.
    """
    jwks_url = getattr(settings, 'SUPABASE_JWKS_URL', '')
    anon_key = getattr(settings, 'SUPABASE_ANON_KEY', '')
    jwt_secret = getattr(settings, 'SUPABASE_JWT_SECRET', '')

    # 1. Try JWKS (The primary method)
    if jwks_url:
        try:
            print(f"Supabase Auth: Fetching keys from {jwks_url}")
            
            headers = {
                "apikey": anon_key,
                "Authorization": f"Bearer {anon_key}"
            } if anon_key else None

            jwks_client = jwt.PyJWKClient(jwks_url, headers=headers)
            signing_key = jwks_client.get_signing_key_from_jwt(token)

            payload = jwt.decode(
                token,
                signing_key.key,
                algorithms=["RS256", "ES256", "HS256"],
                options={"verify_aud": False}
            )
            print("Supabase Auth: Successfully verified using JWKS")
            return payload
        except Exception as e:
            print(f"Supabase Auth: JWKS verification failed: {str(e)}")

    # 2. Final Fallback to Legacy HS256 Secret
    if jwt_secret:
        try:
            payload = jwt.decode(
                token,
                jwt_secret,
                algorithms=["HS256"],
                options={"verify_aud": False}
            )
            print("Supabase Auth: Verified using Legacy Secret")
            return payload
        except Exception as e:
            print(f"Supabase Auth: Legacy Secret verification failed: {str(e)}")

    raise AuthenticationFailed("Supabase token verification failed. No valid verification method succeeded.")
