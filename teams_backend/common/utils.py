import secrets
import string

JOIN_CODE_ALPHABET = string.ascii_uppercase + string.digits
JOIN_CODE_LENGTH = 6


def generate_join_code(model_class, field_name='code', length=JOIN_CODE_LENGTH):
    """Generate a unique join code for a model."""
    for _ in range(100):
        code = ''.join(secrets.choice(JOIN_CODE_ALPHABET) for _ in range(length))
        if not model_class.objects.filter(**{field_name: code}).exists():
            return code
    raise RuntimeError('Could not generate unique join code')
