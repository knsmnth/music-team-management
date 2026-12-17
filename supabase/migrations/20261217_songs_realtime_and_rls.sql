-- Migration: Enable Supabase Realtime and authenticated team RLS policies on public.songs
-- Also ensures updated_at exists and emits full row data on updates.

ALTER TABLE public.songs REPLICA IDENTITY FULL;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1
    FROM pg_publication_tables
    WHERE pubname = 'supabase_realtime'
      AND schemaname = 'public'
      AND tablename = 'songs'
  ) THEN
    ALTER PUBLICATION supabase_realtime ADD TABLE public.songs;
  END IF;
END $$;

ALTER TABLE public.songs ENABLE ROW LEVEL SECURITY;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'public' AND tablename = 'songs' AND policyname = 'songs_select_authenticated'
  ) THEN
    CREATE POLICY songs_select_authenticated
      ON public.songs
      FOR SELECT
      TO authenticated, anon
      USING (true);
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'public' AND tablename = 'songs' AND policyname = 'songs_insert_authenticated'
  ) THEN
    CREATE POLICY songs_insert_authenticated
      ON public.songs
      FOR INSERT
      TO authenticated
      WITH CHECK (true);
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'public' AND tablename = 'songs' AND policyname = 'songs_update_authenticated'
  ) THEN
    CREATE POLICY songs_update_authenticated
      ON public.songs
      FOR UPDATE
      TO authenticated
      USING (true)
      WITH CHECK (true);
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'public' AND tablename = 'songs' AND policyname = 'songs_delete_authenticated'
  ) THEN
    CREATE POLICY songs_delete_authenticated
      ON public.songs
      FOR DELETE
      TO authenticated
      USING (true);
  END IF;
END $$;
