-- Migration: Support target_user_id on notifications & enable Supabase Realtime for profiles and notifications
ALTER TABLE public.notifications
ADD COLUMN IF NOT EXISTS target_user_id TEXT NULL;

CREATE INDEX IF NOT EXISTS idx_notifications_target_user
ON public.notifications (target_user_id);

-- Ensure UPDATE events on profiles emit complete row data for filtered listeners
ALTER TABLE public.profiles REPLICA IDENTITY FULL;

-- Enable Realtime publication for profiles and notifications safely
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1
    FROM pg_publication_tables
    WHERE pubname = 'supabase_realtime'
      AND schemaname = 'public'
      AND tablename = 'profiles'
  ) THEN
    ALTER PUBLICATION supabase_realtime ADD TABLE public.profiles;
  END IF;

  IF NOT EXISTS (
    SELECT 1
    FROM pg_publication_tables
    WHERE pubname = 'supabase_realtime'
      AND schemaname = 'public'
      AND tablename = 'notifications'
  ) THEN
    ALTER PUBLICATION supabase_realtime ADD TABLE public.notifications;
  END IF;
END $$;
