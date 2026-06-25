from rest_framework import generics
from rest_framework.exceptions import NotFound
from rest_framework.parsers import FormParser, MultiPartParser
from rest_framework.permissions import IsAuthenticated

from common.permissions import IsTeacher
from common.scoping import get_classroom_or_404, is_classroom_teacher
from resources.models import Resource
from resources.serializers import ResourceSerializer


class ClassroomResourceListCreateView(generics.ListCreateAPIView):
    permission_classes = [IsAuthenticated]
    serializer_class = ResourceSerializer
    parser_classes = [MultiPartParser, FormParser]

    def get_queryset(self):
        classroom = get_classroom_or_404(self.request.user, self.kwargs['pk'])
        parent = self.request.query_params.get('parent')
        if parent is not None and parent != '':
            qs = Resource.objects.filter(classroom=classroom, parent_id=int(parent))
        else:
            qs = Resource.objects.filter(classroom=classroom, parent__isnull=True)
        qs = qs.order_by('type', '-created_at')
        category = self.request.query_params.get('category')
        if category:
            qs = qs.filter(category=category.upper())
        doc_type = self.request.query_params.get('type')
        if doc_type:
            qs = qs.filter(type=doc_type.upper())
        return qs

    def perform_create(self, serializer):
        classroom = get_classroom_or_404(self.request.user, self.kwargs['pk'])
        serializer.save(classroom=classroom, created_by=self.request.user)


class ResourceDestroyView(generics.DestroyAPIView):
    permission_classes = [IsAuthenticated, IsTeacher]

    def get_object(self):
        resource = Resource.objects.select_related('classroom').filter(pk=self.kwargs['pk']).first()
        if resource is None:
            raise NotFound()
        classroom = get_classroom_or_404(self.request.user, resource.classroom_id)
        if not is_classroom_teacher(self.request.user, classroom):
            raise NotFound()
        return resource
