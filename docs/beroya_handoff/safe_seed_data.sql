-- Reusable, non-personal seed data only.
-- Countries, regions, currencies, and car makes/models are compiled Dart constants
-- in this repository, not database lookup tables, so there is no valid SQL target
-- for them in the current schema.

INSERT INTO public.app_settings (key, value)
VALUES
  ('hide_syria', 'false'::jsonb),
  ('require_car_approval', 'true'::jsonb)
ON CONFLICT (key) DO NOTHING;

-- Intentionally excluded: auth.users, users/profiles, user_devices, cars,
-- favorites, conversations, messages, notifications, search_history, car_views,
-- reviews, ads/banners, storage.objects, tokens, device IDs, and all PII.
