import os
from livekit import api

def generate_livekit_token(identity, name, room_name):
    """
    Generates a LiveKit access token for a user using Cloud API keys.
    """
    # Prefer values from .env if present
    api_key = os.getenv("LIVEKIT_API_KEY", "APIHmimZkbVNn8z")
    api_secret = os.getenv("LIVEKIT_API_SECRET", "y8tnvEnCwtie40nBKifyJjrTtS1D9J29lrlVSqAJZOy")
    
    token = api.AccessToken(api_key, api_secret) \
        .with_identity(str(identity)) \
        .with_name(name) \
        .with_grants(api.VideoGrants(
            room_join=True,
            room=room_name,
            can_publish=True,
            can_subscribe=True,
            can_publish_data=True
        ))
    
    return token.to_jwt()
