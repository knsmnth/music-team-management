# Bansay — Supabase Auth Email Templates Guide

All 6 transactional authentication emails for **Bansay — Worship Team Management** live in [`supabase/templates/`](../supabase/templates/) and are also wired into [`supabase/config.toml`](../supabase/config.toml).

---

## 1. Visual Preview (Before Applying)

Open [`supabase/templates/preview.html`](../supabase/templates/preview.html) directly in Chrome, Edge, or Safari to:
- Inspect all 6 emails rendered with realistic sample data
- Toggle between **Desktop (640px)** and **Mobile (375px)** layouts
- Copy the exact **Subject** or raw **Supabase HTML** with one click

---

## 2. Configure URL Settings First

In **Supabase Dashboard → Authentication → URL Configuration**, verify:

- **Site URL**:
  ```text
  https://music-team-management.vercel.app
  ```
- **Redirect URLs**:
  - `https://music-team-management.vercel.app/auth/callback`
  - `https://music-team-management.vercel.app/reset-password`
  - `https://music-team-management.vercel.app/**`
  - `bansay://app/auth/callback`
  - `http://localhost:*/auth/callback` *(optional for local web dev)*

---

## 3. Apply the 6 Email Templates in Supabase Dashboard

Navigate to **Supabase Dashboard → Authentication → Email Templates**. For each tab below, set the **Subject heading** and paste the full HTML from the matching file into the **Source** editor, then click **Save**.

| # | Supabase Dashboard Tab | Subject Heading | Source HTML File | Supabase Variables Used |
| - | --- | --- | --- | --- |
| 1 | **Confirm sign up** | `Confirm your Bansay account` | [`supabase/templates/confirm_signup.html`](../supabase/templates/confirm_signup.html) | `{{ .SiteURL }}`, `{{ .TokenHash }}` (`type=signup`) |
| 2 | **Invite user** | `You're invited to join Bansay` | [`supabase/templates/invite_user.html`](../supabase/templates/invite_user.html) | `{{ .SiteURL }}`, `{{ .TokenHash }}` (`type=invite`) |
| 3 | **Magic link** | `Your Bansay sign-in link` | [`supabase/templates/magic_link.html`](../supabase/templates/magic_link.html) | `{{ .SiteURL }}`, `{{ .TokenHash }}` (`type=magiclink`) |
| 4 | **Change email address** | `Confirm your new Bansay email address` | [`supabase/templates/change_email.html`](../supabase/templates/change_email.html) | `{{ .SiteURL }}`, `{{ .TokenHash }}`, `{{ .Email }}`, `{{ .NewEmail }}` (`type=email_change`) |
| 5 | **Reset password** | `Reset your Bansay password` | [`supabase/templates/reset_password.html`](../supabase/templates/reset_password.html) | `{{ .SiteURL }}`, `{{ .TokenHash }}` (`type=recovery`) |
| 6 | **Reauthentication** | `Your Bansay verification code` | [`supabase/templates/reauthentication.html`](../supabase/templates/reauthentication.html) | `{{ .Token }}` |

> **Why `token_hash` links?** Linking directly to `{{ .SiteURL }}/auth/callback?token_hash={{ .TokenHash }}&type=...` with a 1-tap confirmation button prevents email security scanners (Gmail / Outlook Safe Links) from pre-clicking and expiring links before the user taps them, and works reliably across different devices and browsers (e.g. signing up on Android and clicking the email in Chrome).

> **Using Supabase CLI?** If your local project is linked (`supabase link --project-ref mbnmbcsehdsmcipiywip`), you can also sync `supabase/config.toml` directly with:
> ```bash
> supabase config push
> ```

---

## 4. Recommended Sender / SMTP Settings (Optional)

Supabase's built-in mailer works for testing, but has strict hourly rate limits (2–4 emails/hour on Free tier). For production church team use, configure a custom SMTP provider (Resend, Postmark, Brevo, or Google Workspace SMTP) under **Project Settings → Authentication → SMTP Settings**:
- **Sender Name**: `Bansay Worship Team`
- **Sender Email**: e.g. `noreply@yourdomain.org`

---

## 5. End-to-End Verification Checklist

1. **Reset Password**: Tap **Forgot password?** on `https://music-team-management.vercel.app/login` (and on Android), verify the branded Bansay email renders cleanly, click **Reset Password**, confirm it opens `/reset-password`, save a new password, and land on `/dashboard`.
2. **Magic Link**: Trigger **Send magic link** from Supabase Dashboard → Users, click **Sign In to Bansay**, and confirm it lands on `/dashboard` without any GoRouter error.
3. **Confirm Sign Up / Invite / Change Email**: Verify each email displays the Bansay icon (`https://music-team-management.vercel.app/icons/Icon-192.png`), blue CTA button, and fallback copyable URL cleanly on both desktop and mobile mail apps.
4. **Reauthentication**: Confirm the 6-digit `{{ .Token }}` verification code displays inside the blue-tinted code card with high contrast.
