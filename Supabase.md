# 🌩️ Supabase Configuration: Virtual Classroom

This document details the configuration and integration of **Supabase** within the Virtual Classroom project, covering Database, Authentication, and Storage.

## 🏗️ Project Overview
*   **Project Reference:** `brtxqiqjxexwbhtgwktk`
*   **Region:** `ap-northeast-1` (Tokyo)
*   **Status:** Production Ready

---

## 🔐 Authentication
The project uses Supabase as the primary Identity Provider, integrated with Django via a custom token exchange flow.

### Google OAuth (One Tap)
*   **Provider:** Google (Enabled)
*   **Client Configuration:** Authorized via Google Cloud Console with the Supabase callback URL:
    `https://brtxqiqjxexwbhtgwktk.supabase.co/auth/v1/callback`

### URL Configuration
*   **Site URL:** `https://virtual-classroom-web-u6eb.onrender.com`
*   **Redirect URLs:**
    *   `https://virtual-classroom-web-u6eb.onrender.com/**`
    *   `com.alvi.virtualroom://login-callback` (Android Deep Link)

### JWT Settings
*   **Algorithm:** ECC (P-256) / ES256
*   **Verification Method:** JWKS (JSON Web Key Set)
*   **JWKS Endpoint:** `https://brtxqiqjxexwbhtgwktk.supabase.co/auth/v1/.well-known/jwks.json`
*   **Legacy Secret:** `dFI0wMqyfMaZeDaXCUwdNBYe0OiWx0VHgPELngt` (Used as a fallback)

---

## 📊 Database (PostgreSQL)
The Django backend connects to Supabase using a managed PostgreSQL instance.

### Connection Details
*   **Host:** `aws-0-ap-northeast-1.pooler.supabase.com`
*   **Port:** `6543` (Transaction Pooler)
*   **User:** `postgres.brtxqiqjxexwbhtgwktk`
*   **SSL Mode:** `require`

*Note: Port 6543 is used for maximum stability on shared hosting environments like Render.*

---

## 📁 Storage (S3-Compatible)
Supabase Storage is used for all media files (Images, PDFs, Assignments) to ensure persistence across Render deployments.

### Bucket Configuration
*   **Name:** `media`
*   **Visibility:** **Public**

### RLS Policies
To allow users to view and upload files, the following **Row Level Security (RLS)** policy is applied to the `media` bucket:
*   **Name:** `Allow Public Access`
*   **Operations:** `SELECT`, `INSERT`
*   **Roles:** `anon`, `authenticated`
*   **Expression:** `true`

### S3 Interoperability
Django connects to this bucket using the standard S3 protocol:
*   **Endpoint URL:** `https://brtxqiqjxexwbhtgwktk.storage.supabase.co/storage/v1/s3`
*   **Region:** `ap-northeast-1`
*   **Custom Domain:** `brtxqiqjxexwbhtgwktk.supabase.co/storage/v1/object/public/media` (Forces public URL generation for browsers)

---

## 🛠️ Backend Integration (Django)
The backend is configured to fetch Supabase public keys securely by passing the **Anon Key** in the request headers:
*   **Headers:**
    *   `apikey`: `[SUPABASE_ANON_KEY]`
    *   `Authorization`: `Bearer [SUPABASE_ANON_KEY]`

---

## 🚀 Key Environment Variables (Render)
These variables are injected into the Render Web Service to complete the link:
*   `DATABASE_URL`: Full postgres connection string.
*   `SUPABASE_URL`: `https://brtxqiqjxexwbhtgwktk.supabase.co`
*   `SUPABASE_ANON_KEY`: Your project's public anon key.
*   `SUPABASE_JWKS_URL`: The path to the public keys.
*   `USE_S3`: `True`
