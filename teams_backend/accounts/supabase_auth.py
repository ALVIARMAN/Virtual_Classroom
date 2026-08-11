import jwt
from django.conf import settings
from rest_framework.exceptions import AuthenticationFailed

def verify_supabase_token(token):
    """
    Verifies a JWT token issued by Supabase using either JWKS (Public Keys)
    or the Legacy JWT Secret (HS256).
    """
    supabase_url = getattr(settings, 'SUPABASE_URL', '').rstrip('/')
    jwt_secret = getattr(settings, 'SUPABASE_JWT_SECRET', '')
    anon_key = getattr(settings, 'SUPABASE_ANON_KEY', '')

    # Try JWKS (Modern ECC) first if URL is available
    if supabase_url:
        try:
            jwks_url = f"{supabase_url}/auth/v1/jwks"
            
            # Supabase requires the Anon Key even for JWKS access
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
            print("Supabase Auth: Verified using JWKS")
            return payload
        except Exception as e:
            print(f"Supabase Auth: JWKS verification failed: {str(e)}")

    # Fallback to Legacy HS256 Secret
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
            raise AuthenticationFailed(f"Legacy Secret verification failed: {str(e)}")

    raise AuthenticationFailed("Token verification failed. No valid keys available or configured.")
