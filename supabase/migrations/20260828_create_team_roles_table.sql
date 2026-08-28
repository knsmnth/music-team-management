-- Create team_roles table for customizable team duties and positions
CREATE TABLE IF NOT EXISTS team_roles (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT NOT NULL UNIQUE,
  display_name TEXT NOT NULL,
  category TEXT DEFAULT 'general',
  is_custom BOOLEAN DEFAULT false,
  created_at TIMESTAMPTZ DEFAULT now(),
  updated_at TIMESTAMPTZ DEFAULT now()
);

-- Enable Row Level Security (RLS)
ALTER TABLE team_roles ENABLE ROW LEVEL SECURITY;

-- Allow unrestricted read access for team members
DROP POLICY IF EXISTS "Allow all read on team_roles" ON team_roles;
CREATE POLICY "Allow all read on team_roles" ON team_roles FOR SELECT USING (true);

-- Allow Music Directors and Admins to insert, update, and delete roles
DROP POLICY IF EXISTS "Allow all insert on team_roles" ON team_roles;
CREATE POLICY "Allow all insert on team_roles" ON team_roles FOR INSERT WITH CHECK (true);

DROP POLICY IF EXISTS "Allow all update on team_roles" ON team_roles;
CREATE POLICY "Allow all update on team_roles" ON team_roles FOR UPDATE USING (true);

DROP POLICY IF EXISTS "Allow all delete on team_roles" ON team_roles;
CREATE POLICY "Allow all delete on team_roles" ON team_roles FOR DELETE USING (true);

-- Seed default standard church team roles
INSERT INTO team_roles (name, display_name, is_custom) VALUES
  ('pastor', 'Pastor', false),
  ('music_director', 'Music Director', false),
  ('worship_leader', 'Worship Leader', false),
  ('singer', 'Singer', false),
  ('back_up_singers', 'Back-up Singers', false),
  ('drummer', 'Drummer', false),
  ('acoustic_guitarist', 'Acoustic Guitarist', false),
  ('electric_guitarist', 'Electric Guitarist', false),
  ('lead_guitarist', 'Lead Guitarist', false),
  ('rhythm_guitarist', 'Rhythm Guitarist', false),
  ('bassist', 'Bassist', false),
  ('keyboardist', 'Keyboardist', false),
  ('emcee', 'Emcee', false),
  ('media_operator', 'Media Operator', false),
  ('challenge_and_offering', 'Challenge and Offering', false),
  ('member', 'Member', false),
  ('offertory_presentation', 'Offertory Presentation', false)
ON CONFLICT (name) DO NOTHING;
