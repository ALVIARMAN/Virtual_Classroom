import jwt
from django.conf import settings
from rest_framework.exceptions import AuthenticationFailed


def verify_supabase_token(token):
    """
    Verifies a JWT token issued by Supabase.
    Requires SUPABASE_JWT_SECRET in settings.
    """
    if not hasattr(settings, 'SUPABASE_JWT_SECRET') or not settings.SUPABASE_JWT_SECRET:
        raise AuthenticationFailed("Supabase JWT Secret is not configured.")

    try:
        # Supabase uses HS256 for its JWTs
        payload = jwt.decode(
            token,
            settings.SUPABASE_JWT_SECRET,
            algorithms=["HS256"],
            options={"verify_aud": False}  # Supabase tokens have specific audience
        )
        return payload
    except jwt.ExpiredSignatureError:
        raise AuthenticationFailed("Token has expired.")
    except jwt.InvalidTokenError as e:
        raise AuthenticationFailed(f"Invalid token: {str(e)}")
    except Exception as e:
        raise AuthenticationFailed(f"Token verification failed: {str(e)}")
