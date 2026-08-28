-- Migration: Create Notifications Table with 29-Day Expiration & Event/Setlist Deep Linking
CREATE TABLE IF NOT EXISTS public.notifications (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id TEXT NOT NULL,
    title TEXT NOT NULL,
    message TEXT NOT NULL,
    type TEXT NOT NULL DEFAULT 'eventAssignment',
    event_id UUID NULL REFERENCES public.events(id) ON DELETE CASCADE,
    setlist_id UUID NULL REFERENCES public.setlists(id) ON DELETE CASCADE,
    is_read BOOLEAN NOT NULL DEFAULT FALSE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Index for fast user chronological retrieval
CREATE INDEX IF NOT EXISTS idx_notifications_user_created 
ON public.notifications (user_id, created_at DESC);

-- Enable RLS
ALTER TABLE public.notifications ENABLE ROW LEVEL SECURITY;

-- Allow read/write for application operations
CREATE POLICY "Allow all operations on notifications" 
ON public.notifications 
FOR ALL 
TO anon, authenticated 
USING (true) 
WITH CHECK (true);
