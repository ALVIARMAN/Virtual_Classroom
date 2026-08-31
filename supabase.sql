-- WARNING: This schema is for context only and is not meant to be run.
-- Table order and constraints may not be valid for execution.

CREATE TABLE public.django_migrations (
  id bigint GENERATED ALWAYS AS IDENTITY NOT NULL,
  app character varying NOT NULL,
  name character varying NOT NULL,
  applied timestamp with time zone NOT NULL,
  CONSTRAINT django_migrations_pkey PRIMARY KEY (id)
);
CREATE TABLE public.django_content_type (
  id integer GENERATED ALWAYS AS IDENTITY NOT NULL,
  app_label character varying NOT NULL,
  model character varying NOT NULL,
  CONSTRAINT django_content_type_pkey PRIMARY KEY (id)
);
CREATE TABLE public.auth_permission (
  id integer GENERATED ALWAYS AS IDENTITY NOT NULL,
  name character varying NOT NULL,
  content_type_id integer NOT NULL,
  codename character varying NOT NULL,
  CONSTRAINT auth_permission_pkey PRIMARY KEY (id),
  CONSTRAINT auth_permission_content_type_id_2f476e4b_fk_django_co FOREIGN KEY (content_type_id) REFERENCES public.django_content_type(id)
);
CREATE TABLE public.auth_group (
  id integer GENERATED ALWAYS AS IDENTITY NOT NULL,
  name character varying NOT NULL UNIQUE,
  CONSTRAINT auth_group_pkey PRIMARY KEY (id)
);
CREATE TABLE public.auth_group_permissions (
  id bigint GENERATED ALWAYS AS IDENTITY NOT NULL,
  group_id integer NOT NULL,
  permission_id integer NOT NULL,
  CONSTRAINT auth_group_permissions_pkey PRIMARY KEY (id),
  CONSTRAINT auth_group_permissions_group_id_b120cbf9_fk_auth_group_id FOREIGN KEY (group_id) REFERENCES public.auth_group(id),
  CONSTRAINT auth_group_permissio_permission_id_84c5c92e_fk_auth_perm FOREIGN KEY (permission_id) REFERENCES public.auth_permission(id)
);
CREATE TABLE public.accounts_user (
  id bigint GENERATED ALWAYS AS IDENTITY NOT NULL,
  password character varying NOT NULL,
  last_login timestamp with time zone,
  is_superuser boolean NOT NULL,
  username character varying NOT NULL UNIQUE,
  first_name character varying NOT NULL,
  last_name character varying NOT NULL,
  is_staff boolean NOT NULL,
  is_active boolean NOT NULL,
  date_joined timestamp with time zone NOT NULL,
  email character varying NOT NULL UNIQUE,
  role character varying NOT NULL,
  avatar_url character varying NOT NULL,
  organization_id bigint,
  avatar character varying,
  CONSTRAINT accounts_user_pkey PRIMARY KEY (id),
  CONSTRAINT accounts_user_organization_id_d808f5ca_fk_organizat FOREIGN KEY (organization_id) REFERENCES public.organizations_organization(id)
);
CREATE TABLE public.accounts_user_groups (
  id bigint GENERATED ALWAYS AS IDENTITY NOT NULL,
  user_id bigint NOT NULL,
  group_id integer NOT NULL,
  CONSTRAINT accounts_user_groups_pkey PRIMARY KEY (id),
  CONSTRAINT accounts_user_groups_user_id_52b62117_fk_accounts_user_id FOREIGN KEY (user_id) REFERENCES public.accounts_user(id),
  CONSTRAINT accounts_user_groups_group_id_bd11a704_fk_auth_group_id FOREIGN KEY (group_id) REFERENCES public.auth_group(id)
);
CREATE TABLE public.organizations_organization (
  id bigint GENERATED ALWAYS AS IDENTITY NOT NULL,
  created_at timestamp with time zone NOT NULL,
  updated_at timestamp with time zone NOT NULL,
  name character varying NOT NULL,
  domain character varying NOT NULL UNIQUE,
  logo_url character varying NOT NULL,
  is_active boolean NOT NULL,
  CONSTRAINT organizations_organization_pkey PRIMARY KEY (id)
);
CREATE TABLE public.organizations_department (
  id bigint GENERATED ALWAYS AS IDENTITY NOT NULL,
  created_at timestamp with time zone NOT NULL,
  updated_at timestamp with time zone NOT NULL,
  name character varying NOT NULL,
  organization_id bigint NOT NULL,
  CONSTRAINT organizations_department_pkey PRIMARY KEY (id),
  CONSTRAINT organizations_depart_organization_id_28713c14_fk_organizat FOREIGN KEY (organization_id) REFERENCES public.organizations_organization(id)
);
CREATE TABLE public.organizations_academicsession (
  id bigint GENERATED ALWAYS AS IDENTITY NOT NULL,
  created_at timestamp with time zone NOT NULL,
  updated_at timestamp with time zone NOT NULL,
  name character varying NOT NULL,
  start_date date NOT NULL,
  end_date date NOT NULL,
  organization_id bigint NOT NULL,
  CONSTRAINT organizations_academicsession_pkey PRIMARY KEY (id),
  CONSTRAINT organizations_academ_organization_id_6c6958a5_fk_organizat FOREIGN KEY (organization_id) REFERENCES public.organizations_organization(id)
);
CREATE TABLE public.organizations_organizationinvite (
  id bigint GENERATED ALWAYS AS IDENTITY NOT NULL,
  created_at timestamp with time zone NOT NULL,
  updated_at timestamp with time zone NOT NULL,
  email character varying NOT NULL,
  role character varying NOT NULL,
  accepted boolean NOT NULL,
  invited_by_id bigint NOT NULL,
  organization_id bigint NOT NULL,
  CONSTRAINT organizations_organizationinvite_pkey PRIMARY KEY (id),
  CONSTRAINT organizations_organi_invited_by_id_c42a253e_fk_accounts_ FOREIGN KEY (invited_by_id) REFERENCES public.accounts_user(id),
  CONSTRAINT organizations_organi_organization_id_6984635f_fk_organizat FOREIGN KEY (organization_id) REFERENCES public.organizations_organization(id)
);
CREATE TABLE public.accounts_user_user_permissions (
  id bigint GENERATED ALWAYS AS IDENTITY NOT NULL,
  user_id bigint NOT NULL,
  permission_id integer NOT NULL,
  CONSTRAINT accounts_user_user_permissions_pkey PRIMARY KEY (id),
  CONSTRAINT accounts_user_user_p_user_id_e4f0a161_fk_accounts_ FOREIGN KEY (user_id) REFERENCES public.accounts_user(id),
  CONSTRAINT accounts_user_user_p_permission_id_113bb443_fk_auth_perm FOREIGN KEY (permission_id) REFERENCES public.auth_permission(id)
);
CREATE TABLE public.django_admin_log (
  id integer GENERATED ALWAYS AS IDENTITY NOT NULL,
  action_time timestamp with time zone NOT NULL,
  object_id text,
  object_repr character varying NOT NULL,
  action_flag smallint NOT NULL CHECK (action_flag >= 0),
  change_message text NOT NULL,
  content_type_id integer,
  user_id bigint NOT NULL,
  CONSTRAINT django_admin_log_pkey PRIMARY KEY (id),
  CONSTRAINT django_admin_log_content_type_id_c4bce8eb_fk_django_co FOREIGN KEY (content_type_id) REFERENCES public.django_content_type(id),
  CONSTRAINT django_admin_log_user_id_c564eba6_fk_accounts_user_id FOREIGN KEY (user_id) REFERENCES public.accounts_user(id)
);
CREATE TABLE public.classrooms_classroom (
  id bigint GENERATED ALWAYS AS IDENTITY NOT NULL,
  created_at timestamp with time zone NOT NULL,
  updated_at timestamp with time zone NOT NULL,
  name character varying NOT NULL,
  code character varying NOT NULL UNIQUE,
  status character varying NOT NULL,
  requires_approval boolean NOT NULL,
  video_link character varying NOT NULL,
  academic_session_id bigint,
  created_by_id bigint NOT NULL,
  department_id bigint,
  organization_id bigint,
  logo character varying,
  logo_url character varying NOT NULL,
  CONSTRAINT classrooms_classroom_pkey PRIMARY KEY (id),
  CONSTRAINT classrooms_classroom_academic_session_id_b66eaf5e_fk_organizat FOREIGN KEY (academic_session_id) REFERENCES public.organizations_academicsession(id),
  CONSTRAINT classrooms_classroom_created_by_id_66b53dac_fk_accounts_user_id FOREIGN KEY (created_by_id) REFERENCES public.accounts_user(id),
  CONSTRAINT classrooms_classroom_department_id_c4163b97_fk_organizat FOREIGN KEY (department_id) REFERENCES public.organizations_department(id),
  CONSTRAINT classrooms_classroom_organization_id_fb312152_fk_organizat FOREIGN KEY (organization_id) REFERENCES public.organizations_organization(id)
);
CREATE TABLE public.announcements_announcement (
  id bigint GENERATED ALWAYS AS IDENTITY NOT NULL,
  created_at timestamp with time zone NOT NULL,
  updated_at timestamp with time zone NOT NULL,
  title character varying NOT NULL,
  content text NOT NULL,
  scheduled_for timestamp with time zone,
  is_published boolean NOT NULL,
  pin_status boolean NOT NULL,
  author_id bigint NOT NULL,
  classroom_id bigint NOT NULL,
  banner_color character varying NOT NULL,
  banner_image character varying,
  subheading character varying NOT NULL,
  CONSTRAINT announcements_announcement_pkey PRIMARY KEY (id),
  CONSTRAINT announcements_announ_author_id_47b59c69_fk_accounts_ FOREIGN KEY (author_id) REFERENCES public.accounts_user(id),
  CONSTRAINT announcements_announ_classroom_id_a816c2c3_fk_classroom FOREIGN KEY (classroom_id) REFERENCES public.classrooms_classroom(id)
);
CREATE TABLE public.announcements_comment (
  id bigint GENERATED ALWAYS AS IDENTITY NOT NULL,
  created_at timestamp with time zone NOT NULL,
  updated_at timestamp with time zone NOT NULL,
  content text NOT NULL,
  announcement_id bigint NOT NULL,
  author_id bigint NOT NULL,
  parent_id bigint,
  CONSTRAINT announcements_comment_pkey PRIMARY KEY (id),
  CONSTRAINT announcements_commen_announcement_id_c673e2d5_fk_announcem FOREIGN KEY (announcement_id) REFERENCES public.announcements_announcement(id),
  CONSTRAINT announcements_comment_author_id_39843f32_fk_accounts_user_id FOREIGN KEY (author_id) REFERENCES public.accounts_user(id),
  CONSTRAINT announcements_commen_parent_id_20c2a808_fk_announcem FOREIGN KEY (parent_id) REFERENCES public.announcements_comment(id)
);
CREATE TABLE public.announcements_reaction (
  id bigint GENERATED ALWAYS AS IDENTITY NOT NULL,
  reaction_type character varying NOT NULL,
  created_at timestamp with time zone NOT NULL,
  announcement_id bigint NOT NULL,
  user_id bigint NOT NULL,
  CONSTRAINT announcements_reaction_pkey PRIMARY KEY (id),
  CONSTRAINT announcements_reacti_announcement_id_d707bd25_fk_announcem FOREIGN KEY (announcement_id) REFERENCES public.announcements_announcement(id),
  CONSTRAINT announcements_reaction_user_id_62b71eab_fk_accounts_user_id FOREIGN KEY (user_id) REFERENCES public.accounts_user(id)
);
CREATE TABLE public.announcements_announcementattachment (
  id bigint GENERATED ALWAYS AS IDENTITY NOT NULL,
  file character varying NOT NULL,
  file_name character varying NOT NULL,
  file_size integer NOT NULL,
  uploaded_at timestamp with time zone NOT NULL,
  announcement_id bigint NOT NULL,
  CONSTRAINT announcements_announcementattachment_pkey PRIMARY KEY (id),
  CONSTRAINT announcements_announ_announcement_id_b90086bb_fk_announcem FOREIGN KEY (announcement_id) REFERENCES public.announcements_announcement(id)
);
CREATE TABLE public.announcements_commentattachment (
  id bigint GENERATED ALWAYS AS IDENTITY NOT NULL,
  file character varying NOT NULL,
  file_name character varying NOT NULL,
  file_size integer NOT NULL,
  uploaded_at timestamp with time zone NOT NULL,
  comment_id bigint NOT NULL,
  CONSTRAINT announcements_commentattachment_pkey PRIMARY KEY (id),
  CONSTRAINT announcements_commen_comment_id_cb330e42_fk_announcem FOREIGN KEY (comment_id) REFERENCES public.announcements_comment(id)
);
CREATE TABLE public.assignments_assignment (
  id bigint GENERATED ALWAYS AS IDENTITY NOT NULL,
  created_at timestamp with time zone NOT NULL,
  updated_at timestamp with time zone NOT NULL,
  title character varying NOT NULL,
  description text NOT NULL,
  max_points numeric NOT NULL,
  deadline timestamp with time zone NOT NULL,
  scheduled_for timestamp with time zone,
  status character varying NOT NULL,
  author_id bigint NOT NULL,
  classroom_id bigint NOT NULL,
  CONSTRAINT assignments_assignment_pkey PRIMARY KEY (id),
  CONSTRAINT assignments_assignment_author_id_58f00ca3_fk_accounts_user_id FOREIGN KEY (author_id) REFERENCES public.accounts_user(id),
  CONSTRAINT assignments_assignme_classroom_id_c4d92a6b_fk_classroom FOREIGN KEY (classroom_id) REFERENCES public.classrooms_classroom(id)
);
CREATE TABLE public.assignments_assignmentattachment (
  id bigint GENERATED ALWAYS AS IDENTITY NOT NULL,
  file character varying NOT NULL,
  file_name character varying NOT NULL,
  file_size integer NOT NULL,
  uploaded_at timestamp with time zone NOT NULL,
  assignment_id bigint NOT NULL,
  CONSTRAINT assignments_assignmentattachment_pkey PRIMARY KEY (id),
  CONSTRAINT assignments_assignme_assignment_id_fe8e6dc8_fk_assignmen FOREIGN KEY (assignment_id) REFERENCES public.assignments_assignment(id)
);
CREATE TABLE public.meetings_meeting (
  id bigint GENERATED ALWAYS AS IDENTITY NOT NULL,
  created_at timestamp with time zone NOT NULL,
  updated_at timestamp with time zone NOT NULL,
  room_name character varying NOT NULL UNIQUE,
  type character varying NOT NULL,
  status character varying NOT NULL,
  start_time timestamp with time zone,
  end_time timestamp with time zone,
  classroom_id bigint,
  created_by_id bigint NOT NULL,
  organization_id bigint,
  CONSTRAINT meetings_meeting_pkey PRIMARY KEY (id),
  CONSTRAINT meetings_meeting_classroom_id_5cf87fcb_fk_classroom FOREIGN KEY (classroom_id) REFERENCES public.classrooms_classroom(id),
  CONSTRAINT meetings_meeting_created_by_id_3eb9ef0c_fk_accounts_user_id FOREIGN KEY (created_by_id) REFERENCES public.accounts_user(id),
  CONSTRAINT meetings_meeting_organization_id_44a104ea_fk_organizat FOREIGN KEY (organization_id) REFERENCES public.organizations_organization(id)
);
CREATE TABLE public.meetings_meetingparticipant (
  id bigint GENERATED ALWAYS AS IDENTITY NOT NULL,
  joined_at timestamp with time zone NOT NULL,
  left_at timestamp with time zone,
  meeting_id bigint NOT NULL,
  user_id bigint NOT NULL,
  CONSTRAINT meetings_meetingparticipant_pkey PRIMARY KEY (id),
  CONSTRAINT meetings_meetingpart_meeting_id_fb3c3c87_fk_meetings_ FOREIGN KEY (meeting_id) REFERENCES public.meetings_meeting(id),
  CONSTRAINT meetings_meetingpart_user_id_1e9c9cd4_fk_accounts_ FOREIGN KEY (user_id) REFERENCES public.accounts_user(id)
);
CREATE TABLE public.attendance_attendancerecord (
  id bigint GENERATED ALWAYS AS IDENTITY NOT NULL,
  created_at timestamp with time zone NOT NULL,
  updated_at timestamp with time zone NOT NULL,
  joined_at timestamp with time zone NOT NULL,
  left_at timestamp with time zone,
  duration_seconds integer NOT NULL,
  device_info character varying NOT NULL,
  connection_quality character varying NOT NULL,
  meeting_id bigint NOT NULL,
  user_id bigint NOT NULL,
  CONSTRAINT attendance_attendancerecord_pkey PRIMARY KEY (id),
  CONSTRAINT attendance_attendanc_meeting_id_7b1ffb2e_fk_meetings_ FOREIGN KEY (meeting_id) REFERENCES public.meetings_meeting(id),
  CONSTRAINT attendance_attendanc_user_id_1bb6e31f_fk_accounts_ FOREIGN KEY (user_id) REFERENCES public.accounts_user(id)
);
CREATE TABLE public.calendar_app_event (
  id bigint GENERATED ALWAYS AS IDENTITY NOT NULL,
  created_at timestamp with time zone NOT NULL,
  updated_at timestamp with time zone NOT NULL,
  title character varying NOT NULL,
  description text NOT NULL,
  start_at timestamp with time zone NOT NULL,
  end_at timestamp with time zone NOT NULL,
  event_type character varying NOT NULL,
  video_link character varying NOT NULL,
  classroom_id bigint,
  created_by_id bigint NOT NULL,
  organization_id bigint,
  CONSTRAINT calendar_app_event_pkey PRIMARY KEY (id),
  CONSTRAINT calendar_app_event_classroom_id_14e1d567_fk_classroom FOREIGN KEY (classroom_id) REFERENCES public.classrooms_classroom(id),
  CONSTRAINT calendar_app_event_created_by_id_7a67b3d3_fk_accounts_user_id FOREIGN KEY (created_by_id) REFERENCES public.accounts_user(id),
  CONSTRAINT calendar_app_event_organization_id_629734a1_fk_organizat FOREIGN KEY (organization_id) REFERENCES public.organizations_organization(id)
);
CREATE TABLE public.chat_conversation (
  id bigint GENERATED ALWAYS AS IDENTITY NOT NULL,
  created_at timestamp with time zone NOT NULL,
  updated_at timestamp with time zone NOT NULL,
  type character varying NOT NULL,
  name character varying NOT NULL,
  classroom_id bigint,
  organization_id bigint,
  CONSTRAINT chat_conversation_pkey PRIMARY KEY (id),
  CONSTRAINT chat_conversation_classroom_id_bee061e0_fk_classroom FOREIGN KEY (classroom_id) REFERENCES public.classrooms_classroom(id),
  CONSTRAINT chat_conversation_organization_id_37517453_fk_organizat FOREIGN KEY (organization_id) REFERENCES public.organizations_organization(id)
);
CREATE TABLE public.chat_message (
  id bigint GENERATED ALWAYS AS IDENTITY NOT NULL,
  created_at timestamp with time zone NOT NULL,
  updated_at timestamp with time zone NOT NULL,
  content text NOT NULL,
  type character varying NOT NULL,
  file_url character varying NOT NULL,
  conversation_id bigint NOT NULL,
  sender_id bigint NOT NULL,
  file character varying,
  file_name character varying NOT NULL,
  is_deleted boolean NOT NULL,
  is_edited boolean NOT NULL,
  CONSTRAINT chat_message_pkey PRIMARY KEY (id),
  CONSTRAINT chat_message_conversation_id_a1207bf4_fk_chat_conversation_id FOREIGN KEY (conversation_id) REFERENCES public.chat_conversation(id),
  CONSTRAINT chat_message_sender_id_991c686c_fk_accounts_user_id FOREIGN KEY (sender_id) REFERENCES public.accounts_user(id)
);
CREATE TABLE public.chat_conversationmember (
  id bigint GENERATED ALWAYS AS IDENTITY NOT NULL,
  joined_at timestamp with time zone NOT NULL,
  conversation_id bigint NOT NULL,
  user_id bigint NOT NULL,
  last_read_message_id bigint,
  CONSTRAINT chat_conversationmember_pkey PRIMARY KEY (id),
  CONSTRAINT chat_conversationmem_conversation_id_84927fb6_fk_chat_conv FOREIGN KEY (conversation_id) REFERENCES public.chat_conversation(id),
  CONSTRAINT chat_conversationmember_user_id_02da1ff6_fk_accounts_user_id FOREIGN KEY (user_id) REFERENCES public.accounts_user(id),
  CONSTRAINT chat_conversationmem_last_read_message_id_b5dcb9a8_fk_chat_mess FOREIGN KEY (last_read_message_id) REFERENCES public.chat_message(id)
);
CREATE TABLE public.chat_messagereaction (
  id bigint GENERATED ALWAYS AS IDENTITY NOT NULL,
  emoji character varying NOT NULL,
  created_at timestamp with time zone NOT NULL,
  message_id bigint NOT NULL,
  user_id bigint NOT NULL,
  CONSTRAINT chat_messagereaction_pkey PRIMARY KEY (id),
  CONSTRAINT chat_messagereaction_message_id_ce403450_fk_chat_message_id FOREIGN KEY (message_id) REFERENCES public.chat_message(id),
  CONSTRAINT chat_messagereaction_user_id_2772da4b_fk_accounts_user_id FOREIGN KEY (user_id) REFERENCES public.accounts_user(id)
);
CREATE TABLE public.enrollments_enrollment (
  id bigint GENERATED ALWAYS AS IDENTITY NOT NULL,
  created_at timestamp with time zone NOT NULL,
  updated_at timestamp with time zone NOT NULL,
  role character varying NOT NULL,
  status character varying NOT NULL,
  approved_by_id bigint,
  classroom_id bigint NOT NULL,
  user_id bigint NOT NULL,
  CONSTRAINT enrollments_enrollment_pkey PRIMARY KEY (id),
  CONSTRAINT enrollments_enrollme_approved_by_id_c6da32d8_fk_accounts_ FOREIGN KEY (approved_by_id) REFERENCES public.accounts_user(id),
  CONSTRAINT enrollments_enrollme_classroom_id_390d383e_fk_classroom FOREIGN KEY (classroom_id) REFERENCES public.classrooms_classroom(id),
  CONSTRAINT enrollments_enrollment_user_id_3246abf4_fk_accounts_user_id FOREIGN KEY (user_id) REFERENCES public.accounts_user(id)
);
CREATE TABLE public.notifications_notification (
  id bigint GENERATED ALWAYS AS IDENTITY NOT NULL,
  created_at timestamp with time zone NOT NULL,
  updated_at timestamp with time zone NOT NULL,
  title character varying NOT NULL,
  body text NOT NULL,
  type character varying NOT NULL,
  relative_link character varying NOT NULL,
  is_read boolean NOT NULL,
  user_id bigint NOT NULL,
  CONSTRAINT notifications_notification_pkey PRIMARY KEY (id),
  CONSTRAINT notifications_notification_user_id_b5e8c0ff_fk_accounts_user_id FOREIGN KEY (user_id) REFERENCES public.accounts_user(id)
);
CREATE TABLE public.notifications_fcmdevice (
  id bigint GENERATED ALWAYS AS IDENTITY NOT NULL,
  registration_id character varying NOT NULL UNIQUE,
  device_id character varying,
  device_type character varying NOT NULL,
  active boolean NOT NULL,
  created_at timestamp with time zone NOT NULL,
  updated_at timestamp with time zone NOT NULL,
  user_id bigint NOT NULL,
  CONSTRAINT notifications_fcmdevice_pkey PRIMARY KEY (id),
  CONSTRAINT notifications_fcmdevice_user_id_f12d0919_fk_accounts_user_id FOREIGN KEY (user_id) REFERENCES public.accounts_user(id)
);
CREATE TABLE public.resources_resource (
  id bigint GENERATED ALWAYS AS IDENTITY NOT NULL,
  created_at timestamp with time zone NOT NULL,
  updated_at timestamp with time zone NOT NULL,
  name character varying NOT NULL,
  type character varying NOT NULL,
  file character varying,
  link_url character varying NOT NULL,
  classroom_id bigint NOT NULL,
  created_by_id bigint NOT NULL,
  parent_id bigint,
  category character varying NOT NULL,
  CONSTRAINT resources_resource_pkey PRIMARY KEY (id),
  CONSTRAINT resources_resource_classroom_id_78768da0_fk_classroom FOREIGN KEY (classroom_id) REFERENCES public.classrooms_classroom(id),
  CONSTRAINT resources_resource_created_by_id_2e0db71e_fk_accounts_user_id FOREIGN KEY (created_by_id) REFERENCES public.accounts_user(id),
  CONSTRAINT resources_resource_parent_id_d7ab2ec4_fk_resources_resource_id FOREIGN KEY (parent_id) REFERENCES public.resources_resource(id)
);
CREATE TABLE public.django_session (
  session_key character varying NOT NULL,
  session_data text NOT NULL,
  expire_date timestamp with time zone NOT NULL,
  CONSTRAINT django_session_pkey PRIMARY KEY (session_key)
);
CREATE TABLE public.submissions_submission (
  id bigint GENERATED ALWAYS AS IDENTITY NOT NULL,
  created_at timestamp with time zone NOT NULL,
  updated_at timestamp with time zone NOT NULL,
  status character varying NOT NULL,
  submitted_at timestamp with time zone NOT NULL,
  feedback text NOT NULL,
  points_awarded numeric,
  graded_at timestamp with time zone,
  grade_status character varying NOT NULL,
  assignment_id bigint NOT NULL,
  graded_by_id bigint,
  student_id bigint NOT NULL,
  CONSTRAINT submissions_submission_pkey PRIMARY KEY (id),
  CONSTRAINT submissions_submissi_assignment_id_2b14186a_fk_assignmen FOREIGN KEY (assignment_id) REFERENCES public.assignments_assignment(id),
  CONSTRAINT submissions_submissi_graded_by_id_b3977003_fk_accounts_ FOREIGN KEY (graded_by_id) REFERENCES public.accounts_user(id),
  CONSTRAINT submissions_submission_student_id_3d2cf37a_fk_accounts_user_id FOREIGN KEY (student_id) REFERENCES public.accounts_user(id)
);
CREATE TABLE public.submissions_submissionfile (
  id bigint GENERATED ALWAYS AS IDENTITY NOT NULL,
  file character varying NOT NULL,
  file_name character varying NOT NULL,
  file_size integer NOT NULL,
  uploaded_at timestamp with time zone NOT NULL,
  submission_id bigint NOT NULL,
  CONSTRAINT submissions_submissionfile_pkey PRIMARY KEY (id),
  CONSTRAINT submissions_submissi_submission_id_6e013eb6_fk_submissio FOREIGN KEY (submission_id) REFERENCES public.submissions_submission(id)
);
CREATE TABLE public.token_blacklist_blacklistedtoken (
  id bigint GENERATED ALWAYS AS IDENTITY NOT NULL,
  blacklisted_at timestamp with time zone NOT NULL,
  token_id bigint NOT NULL UNIQUE,
  CONSTRAINT token_blacklist_blacklistedtoken_pkey PRIMARY KEY (id),
  CONSTRAINT token_blacklist_blacklistedtoken_token_id_3cc7fe56_fk FOREIGN KEY (token_id) REFERENCES public.token_blacklist_outstandingtoken(id)
);
CREATE TABLE public.token_blacklist_outstandingtoken (
  id bigint GENERATED ALWAYS AS IDENTITY NOT NULL,
  token text NOT NULL,
  created_at timestamp with time zone,
  expires_at timestamp with time zone NOT NULL,
  user_id bigint,
  jti character varying NOT NULL UNIQUE,
  CONSTRAINT token_blacklist_outstandingtoken_pkey PRIMARY KEY (id),
  CONSTRAINT token_blacklist_outs_user_id_83bc629a_fk_accounts_ FOREIGN KEY (user_id) REFERENCES public.accounts_user(id)
);