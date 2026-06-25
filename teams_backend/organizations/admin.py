from django.contrib import admin

from organizations.models import AcademicSession, Department, Organization, OrganizationInvite


@admin.register(Organization)
class OrganizationAdmin(admin.ModelAdmin):
    list_display = ('name', 'domain', 'is_active', 'created_at')
    search_fields = ('name', 'domain')


admin.site.register(Department)
admin.site.register(AcademicSession)
admin.site.register(OrganizationInvite)
