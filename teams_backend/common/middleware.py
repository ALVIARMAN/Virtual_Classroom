class TenantMiddleware:
    """Sets organization context on the request for org-linked users."""

    def __init__(self, get_response):
        self.get_response = get_response

    def __call__(self, request):
        request.organization = None
        user = getattr(request, 'user', None)
        if user and user.is_authenticated and user.organization_id:
            request.organization = user.organization
        return self.get_response(request)
