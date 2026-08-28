-- Migration: Add video_attachments column to setlists table
-- Created at: 2026-08-28
ALTER TABLE setlists ADD COLUMN IF NOT EXISTS video_attachments jsonb DEFAULT '[]'::jsonb;
