import csv
import io
from collections import defaultdict

from django.db.models import Avg, Max, Min
from django.http import HttpResponse
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response
from rest_framework.views import APIView

from assignments.models import Assignment
from common.scoping import get_classroom_or_404, is_classroom_teacher
from enrollments.models import Enrollment
from submissions.models import Submission


def _percentage(points, max_points):
    if not max_points:
        return 0
    return round((points / max_points) * 100, 1)


def _distribution_bucket(percentage):
    if percentage >= 100:
        return '90-100'
    lower = int(percentage // 10) * 10
    upper = lower + 10
    return f'{lower}-{upper}'


class ClassroomGradeStatsView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request, pk):
        classroom = get_classroom_or_404(request.user, pk)
        stats = Submission.objects.filter(
            assignment__classroom=classroom,
            grade_status=Submission.GradeStatus.PUBLISHED,
            points_awarded__isnull=False,
        ).aggregate(
            average=Avg('points_awarded'),
            high=Max('points_awarded'),
            low=Min('points_awarded'),
        )
        return Response({
            'classroom_id': classroom.id,
            'average': stats['average'],
            'high': stats['high'],
            'low': stats['low'],
        })


class ClassroomGradeDashboardView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request, pk):
        classroom = get_classroom_or_404(request.user, pk)
        if not is_classroom_teacher(request.user, classroom):
            from rest_framework.exceptions import NotFound
            raise NotFound()

        published_submissions = Submission.objects.filter(
            assignment__classroom=classroom,
            grade_status=Submission.GradeStatus.PUBLISHED,
            points_awarded__isnull=False,
        ).select_related('student', 'assignment')

        stats = published_submissions.aggregate(
            average=Avg('points_awarded'),
            high=Max('points_awarded'),
            low=Min('points_awarded'),
        )

        student_scores = defaultdict(list)
        for sub in published_submissions:
            student_scores[sub.student_id].append({
                'points': sub.points_awarded,
                'max_points': sub.assignment.max_points,
                'name': sub.student.full_name,
            })

        performers = []
        for student_id, scores in student_scores.items():
            if not scores:
                continue
            percentages = [_percentage(s['points'], s['max_points']) for s in scores]
            performers.append({
                'student_id': student_id,
                'student_name': scores[0]['name'],
                'average_percentage': round(sum(percentages) / len(percentages), 1),
                'graded_count': len(scores),
            })
        performers.sort(key=lambda x: x['average_percentage'], reverse=True)

        distribution_counts = defaultdict(int)
        for sub in published_submissions:
            bucket = _distribution_bucket(_percentage(sub.points_awarded, sub.assignment.max_points))
            distribution_counts[bucket] += 1

        distribution = [
            {'bucket': bucket, 'count': distribution_counts.get(bucket, 0)}
            for bucket in (
                '0-10', '10-20', '20-30', '30-40', '40-50',
                '50-60', '60-70', '70-80', '80-90', '90-100'
            )
        ]

        # Missing submissions
        student_ids = set(
            Enrollment.objects.filter(
                classroom=classroom,
                role=Enrollment.Role.STUDENT,
                status=Enrollment.Status.APPROVED,
            ).values_list('user_id', flat=True)
        )
        published_assignments = Assignment.objects.filter(
            classroom=classroom,
            status=Assignment.Status.PUBLISHED,
        )
        missing = []
        for assignment in published_assignments:
            submitted_ids = set(
                Submission.objects.filter(assignment=assignment).values_list('student_id', flat=True)
            )
            for student_id in student_ids - submitted_ids:
                from django.contrib.auth import get_user_model
                user = get_user_model().objects.filter(pk=student_id).first()
                if user:
                    missing.append({
                        'student_id': student_id,
                        'student_name': user.full_name,
                        'assignment_id': assignment.id,
                        'assignment_title': assignment.title,
                    })

        # Calculate per-assignment statistics
        submissions_by_assignment = defaultdict(list)
        for sub in published_submissions:
            submissions_by_assignment[sub.assignment_id].append(sub)

        assignment_averages = (
            published_submissions.values('assignment_id', 'assignment__title')
            .annotate(
                average=Avg('points_awarded'),
                max_points=Max('assignment__max_points'),
                high=Max('points_awarded'),
                low=Min('points_awarded')
            )
            .order_by('assignment__title')
        )

        per_assignment = []
        total_pct = 0
        valid_assignments = 0

        for row in assignment_averages:
            aid = row['assignment_id']
            avg_pts = row['average']
            max_pts = row['max_points']
            pct = _percentage(avg_pts, max_pts)

            student_marks = [
                {
                    'student_name': s.student.full_name,
                    'points': s.points_awarded,
                    'percentage': _percentage(s.points_awarded, s.assignment.max_points)
                }
                for s in sorted(submissions_by_assignment[aid], key=lambda x: x.student.full_name)
            ]

            per_assignment.append({
                'assignment_id': aid,
                'assignment_title': row['assignment__title'],
                'average': round(avg_pts, 1) if avg_pts is not None else None,
                'max_points': max_pts,
                'average_percentage': pct,
                'high': row['high'],
                'low': row['low'],
                'student_marks': student_marks,
            })

            if pct is not None:
                total_pct += pct
                valid_assignments += 1

        class_avg_pct = round(total_pct / valid_assignments, 1) if valid_assignments > 0 else 0

        # Pending grading items
        pending_submissions = Submission.objects.filter(
            assignment__classroom=classroom,
            status__in=[Submission.Status.SUBMITTED, Submission.Status.LATE],
        ).exclude(
            grade_status=Submission.GradeStatus.PUBLISHED,
        ).select_related('student', 'assignment')

        pending_items = [
            {
                'submission_id': s.id,
                'student_name': s.student.full_name,
                'assignment_id': s.assignment_id,
                'assignment_title': s.assignment.title,
                'max_points': s.assignment.max_points,
                'status': s.status,
            }
            for s in pending_submissions
        ]

        return Response({
            'classroom_id': classroom.id,
            'average_percentage': class_avg_pct,
            'top_performers': performers[:5],
            'lowest_performers': list(reversed(performers[-5:])),
            'grade_distribution': distribution,
            'per_assignment_stats': per_assignment,
            'missing_submissions': missing[:50],
            'pending_count': len(pending_items),
            'pending_items': pending_items,
        })


class ClassroomStudentGradeTrendView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request, pk):
        classroom = get_classroom_or_404(request.user, pk)
        submissions = Submission.objects.filter(
            student=request.user,
            assignment__classroom=classroom,
            grade_status=Submission.GradeStatus.PUBLISHED,
            points_awarded__isnull=False,
        ).select_related('assignment').order_by('graded_at')

        trend = [
            {
                'assignment_id': s.assignment_id,
                'assignment_title': s.assignment.title,
                'points_awarded': s.points_awarded,
                'max_points': s.assignment.max_points,
                'percentage': _percentage(s.points_awarded, s.assignment.max_points),
                'graded_at': s.graded_at,
            }
            for s in submissions
        ]
        return Response({'trend': trend, 'classroom_id': classroom.id})


class ClassroomGradesExportView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request, pk):
        classroom = get_classroom_or_404(request.user, pk)
        if not is_classroom_teacher(request.user, classroom):
            from rest_framework.exceptions import NotFound
            raise NotFound()

        # Get all approved students
        students = list(Enrollment.objects.filter(
            classroom=classroom,
            role=Enrollment.Role.STUDENT,
            status=Enrollment.Status.APPROVED,
        ).select_related('user').order_by('user__first_name', 'user__last_name'))

        # Get all published assignments
        assignments = list(Assignment.objects.filter(
            classroom=classroom,
            status=Assignment.Status.PUBLISHED,
        ).order_by('created_at'))

        # Get all submissions for these assignments
        submissions_list = Submission.objects.filter(
            assignment__classroom=classroom,
            assignment__status=Assignment.Status.PUBLISHED,
        ).select_related('student', 'assignment')

        # Map submissions for quick lookup: (student_id, assignment_id) -> submission
        submission_map = {
            (s.student_id, s.assignment_id): s for s in submissions_list
        }

        buffer = io.StringIO()
        writer = csv.writer(buffer)

        # Header: Student Name, [Assignment Titles...]
        header = ['Student']
        for a in assignments:
            header.append(f"{a.title} (max {a.max_points})")
        writer.writerow(header)

        # Rows: One per student
        for enrollment in students:
            student = enrollment.user
            row = [student.full_name]
            for a in assignments:
                sub = submission_map.get((student.id, a.id))
                if sub and sub.points_awarded is not None:
                    row.append(sub.points_awarded)
                elif sub:
                    row.append(f"Submitted ({sub.status})")
                else:
                    row.append('N/A')
            writer.writerow(row)

        response = HttpResponse(buffer.getvalue(), content_type='text/csv')
        response['Content-Disposition'] = f'attachment; filename="class_{classroom.id}_gradebook.csv"'
        return response


class StudentGradeTrendView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):
        submissions = Submission.objects.filter(
            student=request.user,
            grade_status=Submission.GradeStatus.PUBLISHED,
            points_awarded__isnull=False,
        ).select_related('assignment').order_by('graded_at')

        trend = [
            {
                'assignment_id': s.assignment_id,
                'assignment_title': s.assignment.title,
                'points_awarded': s.points_awarded,
                'max_points': s.assignment.max_points,
                'percentage': _percentage(s.points_awarded, s.assignment.max_points),
                'graded_at': s.graded_at,
            }
            for s in submissions
        ]
        return Response({'trend': trend})
