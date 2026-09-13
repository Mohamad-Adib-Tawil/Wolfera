-- Wolfera -> Beroya local handoff: schema only.
-- Generated from database_schema.sql and repository SQL as of 2026-09-10.
-- No exported rows, auth identities, storage objects, or secret values are present.
-- Live catalog access was unavailable; see current_schema_diff.md for provenance.

CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

CREATE TABLE public.users (
  id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  full_name text NOT NULL,
  email text UNIQUE NOT NULL,
  phone_number text,
  avatar_url text,
  photo_url text,
  location text,
  city text,
  country text,
  is_dealer boolean DEFAULT false,
  dealer_name text,
  dealer_license text,
  rating numeric(3,2) DEFAULT 0.00,
  total_reviews integer DEFAULT 0,
  is_admin boolean DEFAULT false,
  is_super_admin boolean DEFAULT false,
  preferred_language text,
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now(),
  CONSTRAINT users_preferred_language_check
    CHECK (preferred_language IS NULL OR preferred_language IN ('en', 'ar'))
);

CREATE TABLE public.cars (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id uuid NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  brand text NOT NULL,
  model text NOT NULL,
  year integer NOT NULL,
  price numeric(12,2) NOT NULL,
  currency text DEFAULT 'USD',
  mileage integer,
  transmission text CHECK (transmission IN ('manual','automatic','cvt','dct')),
  fuel_type text CHECK (fuel_type IN ('petrol','diesel','electric','hybrid','plug-in-hybrid')),
  body_type text,
  color text,
  engine_capacity numeric(3,1),
  cylinders integer,
  seats integer,
  doors integer,
  drive_type text CHECK (drive_type IN ('fwd','rwd','awd','4wd')),
  condition text CHECK (condition IN ('new','used','certified')),
  accidents_history boolean DEFAULT false,
  service_history boolean DEFAULT false,
  warranty boolean DEFAULT false,
  warranty_details text,
  title text NOT NULL,
  description text,
  safety_features jsonb DEFAULT '[]'::jsonb,
  interior_features jsonb DEFAULT '[]'::jsonb,
  exterior_features jsonb DEFAULT '[]'::jsonb,
  main_image_url text,
  image_urls jsonb DEFAULT '[]'::jsonb,
  location text,
  city text,
  country text,
  latitude numeric(10,8),
  longitude numeric(11,8),
  status text DEFAULT 'active' CHECK (status IN ('active','sold','pending','inactive')),
  views_count integer DEFAULT 0,
  favorites_count integer DEFAULT 0,
  is_featured boolean DEFAULT false,
  listing_type text DEFAULT 'sale' CHECK (listing_type IN ('sale','rent','both')),
  rental_period text CHECK (rental_period IS NULL OR rental_period IN ('day','week','month','3months','6months','year')),
  rental_price_per_day numeric,
  rental_price_per_week numeric,
  rental_price_per_month numeric,
  rental_price_per_3months numeric,
  rental_price_per_6months numeric,
  rental_price_per_year numeric,
  removed_by uuid REFERENCES public.users(id) ON DELETE SET NULL,
  removed_at timestamptz,
  removal_reason text,
  approval_status text DEFAULT 'approved' CHECK (approval_status IN ('pending','approved')),
  approved_by uuid REFERENCES public.users(id) ON DELETE SET NULL,
  approved_at timestamptz,
  rejected_by uuid REFERENCES public.users(id) ON DELETE SET NULL,
  rejected_at timestamptz,
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now(),
  sold_at timestamptz
);

CREATE TABLE public.favorites (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  car_id uuid NOT NULL REFERENCES public.cars(id) ON DELETE CASCADE,
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now(),
  CONSTRAINT favorites_user_car_unique UNIQUE (user_id, car_id)
);

CREATE TABLE public.conversations (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  car_id uuid REFERENCES public.cars(id) ON DELETE CASCADE,
  buyer_id uuid NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  seller_id uuid NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  last_message text,
  last_message_at timestamptz,
  buyer_unread_count integer DEFAULT 0,
  seller_unread_count integer DEFAULT 0,
  is_active boolean DEFAULT true,
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now(),
  UNIQUE (car_id, buyer_id, seller_id)
);

CREATE TABLE public.messages (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  conversation_id uuid NOT NULL REFERENCES public.conversations(id) ON DELETE CASCADE,
  sender_id uuid NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  message_text text NOT NULL,
  message_type varchar(20) DEFAULT 'text' CHECK (message_type IN ('text','image','offer')),
  attachments text[] DEFAULT ARRAY[]::text[],
  is_read boolean DEFAULT false,
  read_at timestamptz,
  created_at timestamptz DEFAULT now()
);

CREATE TABLE public.reviews (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  reviewer_id uuid NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  reviewed_user_id uuid NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  car_id uuid REFERENCES public.cars(id) ON DELETE SET NULL,
  rating integer NOT NULL CHECK (rating BETWEEN 1 AND 5),
  comment text,
  created_at timestamptz DEFAULT now(),
  UNIQUE (reviewer_id, reviewed_user_id, car_id)
);

CREATE TABLE public.notifications (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  sender_id uuid REFERENCES public.users(id) ON DELETE SET NULL,
  title text NOT NULL,
  body text NOT NULL,
  type text NOT NULL DEFAULT 'general',
  data jsonb DEFAULT '{}'::jsonb,
  is_read boolean DEFAULT false,
  read_at timestamptz,
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now(),
  CONSTRAINT notifications_type_check CHECK (type IN (
    'general','new_message','new_offer','car_like','car_comment','car_removed',
    'car_rejected','price_change','price_drop','message','favorite','review',
    'offer','offer_new','offer_updated','new_car','car_updated',
    'car_status_changed','car_state_changed','test'
  )) NOT VALID
);

CREATE TABLE public.search_history (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id uuid NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  search_query text,
  filters jsonb DEFAULT '{}'::jsonb,
  results_count integer DEFAULT 0,
  created_at timestamptz DEFAULT now()
);

CREATE TABLE public.car_views (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  car_id uuid NOT NULL REFERENCES public.cars(id) ON DELETE CASCADE,
  user_id uuid REFERENCES public.users(id) ON DELETE CASCADE,
  ip_address text,
  created_at timestamptz DEFAULT now()
);

CREATE TABLE public.user_devices (
  token text PRIMARY KEY,
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  platform text NOT NULL CHECK (platform IN ('android','ios','other')),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE public.app_settings (
  id bigserial PRIMARY KEY,
  key text UNIQUE NOT NULL,
  value jsonb,
  updated_at timestamptz DEFAULT now(),
  created_at timestamptz DEFAULT now()
);

-- Runtime-required by AdsService. The repository has only the link_url delta;
-- the base definition below is reconstructed from the app's explicit contract.
CREATE TABLE public.ads (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  image_url text NOT NULL,
  storage_path text NOT NULL,
  link_url text,
  start_at timestamptz NOT NULL,
  end_at timestamptz NOT NULL,
  created_at timestamptz DEFAULT now(),
  CHECK (end_at > start_at)
);

CREATE INDEX idx_cars_user_id ON public.cars(user_id);
CREATE INDEX idx_cars_status ON public.cars(status);
CREATE INDEX idx_cars_brand_model ON public.cars(brand, model);
CREATE INDEX idx_cars_price ON public.cars(price);
CREATE INDEX idx_cars_year ON public.cars(year);
CREATE INDEX idx_cars_location ON public.cars(city, country);
CREATE INDEX idx_cars_created_at ON public.cars(created_at DESC);
CREATE INDEX idx_cars_listing_type ON public.cars(listing_type);
CREATE INDEX idx_cars_approval_status ON public.cars(approval_status);
CREATE INDEX idx_cars_approval_created_at ON public.cars(approval_status, created_at DESC);
CREATE INDEX idx_cars_store_directory ON public.cars(approval_status, status, user_id, created_at DESC);
CREATE INDEX idx_users_store_location ON public.users(lower(country), lower(city));
CREATE INDEX idx_favorites_user_id ON public.favorites(user_id);
CREATE INDEX idx_favorites_car_id ON public.favorites(car_id);
CREATE INDEX idx_favorites_created_at ON public.favorites(created_at DESC);
CREATE INDEX idx_messages_conversation_id ON public.messages(conversation_id);
CREATE INDEX idx_messages_sender_id ON public.messages(sender_id);
CREATE INDEX idx_messages_created_at ON public.messages(created_at DESC);
CREATE INDEX idx_conversations_buyer_id ON public.conversations(buyer_id);
CREATE INDEX idx_conversations_seller_id ON public.conversations(seller_id);
CREATE INDEX idx_conversations_car_id ON public.conversations(car_id);
CREATE INDEX idx_notifications_user_id ON public.notifications(user_id);
CREATE INDEX idx_notifications_sender_id ON public.notifications(sender_id);
CREATE INDEX idx_notifications_created_at ON public.notifications(created_at DESC);
CREATE INDEX idx_notifications_read_at ON public.notifications(read_at);
CREATE INDEX idx_notifications_type ON public.notifications(type);
CREATE INDEX idx_app_settings_key ON public.app_settings(key);

ALTER TABLE public.users ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.cars ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.favorites ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.conversations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.messages ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.reviews ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notifications ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.search_history ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.car_views ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.user_devices ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.app_settings ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ads ENABLE ROW LEVEL SECURITY;

-- Declared before policies that reference it; replaced below with the same body
-- alongside the remaining functions for readability of the inventory.
CREATE OR REPLACE FUNCTION public.is_current_user_admin() RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
  SELECT EXISTS (SELECT 1 FROM public.users u WHERE u.id = auth.uid() AND (u.is_admin OR u.is_super_admin));
$$;

CREATE POLICY "Users can view all profiles" ON public.users FOR SELECT USING (true);
CREATE POLICY "Users can insert own profile" ON public.users FOR INSERT WITH CHECK (auth.uid() = id);
CREATE POLICY "Users can update own profile" ON public.users FOR UPDATE USING (auth.uid() = id) WITH CHECK (auth.uid() = id);

CREATE POLICY "Approved cars are viewable by everyone" ON public.cars FOR SELECT USING (
  approval_status = 'approved' OR auth.uid() = user_id OR public.is_current_user_admin()
);
CREATE POLICY "Users can insert own cars" ON public.cars FOR INSERT WITH CHECK (auth.uid() = user_id);
CREATE POLICY "Users can update own cars" ON public.cars FOR UPDATE USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);
CREATE POLICY "Users can delete own cars" ON public.cars FOR DELETE USING (auth.uid() = user_id);
CREATE POLICY "Admins can update any cars" ON public.cars FOR UPDATE TO authenticated
  USING (public.is_current_user_admin()) WITH CHECK (public.is_current_user_admin() OR auth.uid() = user_id);
CREATE POLICY "Admins can delete any cars" ON public.cars FOR DELETE TO authenticated USING (public.is_current_user_admin());
CREATE POLICY "Admins can approve or reject cars" ON public.cars FOR UPDATE TO authenticated
  USING (public.is_current_user_admin()) WITH CHECK (public.is_current_user_admin());
CREATE POLICY "Admins can delete rejected cars" ON public.cars FOR DELETE TO authenticated USING (public.is_current_user_admin());

CREATE POLICY "Users can view own favorites" ON public.favorites FOR SELECT USING (auth.uid() = user_id);
CREATE POLICY "Users can insert own favorites" ON public.favorites FOR INSERT WITH CHECK (auth.uid() = user_id);
CREATE POLICY "Users can delete own favorites" ON public.favorites FOR DELETE USING (auth.uid() = user_id);
CREATE POLICY "Users can update own favorites" ON public.favorites FOR UPDATE USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);

CREATE POLICY conversations_select_policy ON public.conversations FOR SELECT USING (auth.uid() = buyer_id OR auth.uid() = seller_id);
CREATE POLICY conversations_insert_policy ON public.conversations FOR INSERT WITH CHECK (auth.uid() IS NOT NULL);
CREATE POLICY conversations_update_policy ON public.conversations FOR UPDATE
  USING (auth.uid() = buyer_id OR auth.uid() = seller_id)
  WITH CHECK (auth.uid() = buyer_id OR auth.uid() = seller_id);
CREATE POLICY messages_select_policy ON public.messages FOR SELECT USING (
  EXISTS (SELECT 1 FROM public.conversations c WHERE c.id = conversation_id AND auth.uid() IN (c.buyer_id, c.seller_id))
);
CREATE POLICY messages_insert_policy ON public.messages FOR INSERT WITH CHECK (
  auth.uid() = sender_id AND EXISTS (SELECT 1 FROM public.conversations c WHERE c.id = conversation_id AND auth.uid() IN (c.buyer_id, c.seller_id))
);
CREATE POLICY messages_update_policy ON public.messages FOR UPDATE USING (
  EXISTS (SELECT 1 FROM public.conversations c WHERE c.id = conversation_id AND auth.uid() IN (c.buyer_id, c.seller_id))
) WITH CHECK (
  EXISTS (SELECT 1 FROM public.conversations c WHERE c.id = conversation_id AND auth.uid() IN (c.buyer_id, c.seller_id))
);

CREATE POLICY "Users can view their own notifications" ON public.notifications FOR SELECT TO authenticated USING (user_id = auth.uid());
CREATE POLICY "Authenticated users can send notifications" ON public.notifications FOR INSERT TO authenticated WITH CHECK (true);
CREATE POLICY "Users can update their own notifications" ON public.notifications FOR UPDATE TO authenticated USING (user_id = auth.uid()) WITH CHECK (user_id = auth.uid());
CREATE POLICY "Users can delete their own notifications" ON public.notifications FOR DELETE TO authenticated USING (user_id = auth.uid());

CREATE POLICY user_devices_insert_self ON public.user_devices FOR INSERT WITH CHECK (auth.uid() = user_id);
CREATE POLICY user_devices_update_self ON public.user_devices FOR UPDATE USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);
CREATE POLICY user_devices_select_self ON public.user_devices FOR SELECT USING (auth.uid() = user_id);
CREATE POLICY user_devices_delete_self ON public.user_devices FOR DELETE USING (auth.uid() = user_id);

CREATE POLICY "Anyone can read app settings" ON public.app_settings FOR SELECT USING (true);
CREATE POLICY "Only super admin can update app settings" ON public.app_settings FOR ALL
  USING (EXISTS (SELECT 1 FROM public.users u WHERE u.id = auth.uid() AND u.is_super_admin))
  WITH CHECK (EXISTS (SELECT 1 FROM public.users u WHERE u.id = auth.uid() AND u.is_super_admin));

CREATE OR REPLACE FUNCTION public.update_updated_at_column() RETURNS trigger
LANGUAGE plpgsql AS $$ BEGIN NEW.updated_at = now(); RETURN NEW; END $$;
CREATE OR REPLACE FUNCTION public.update_favorites_updated_at() RETURNS trigger
LANGUAGE plpgsql AS $$ BEGIN NEW.updated_at = now(); RETURN NEW; END $$;
CREATE OR REPLACE FUNCTION public.handle_updated_at() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER AS $$ BEGIN NEW.updated_at = now(); RETURN NEW; END $$;

CREATE OR REPLACE FUNCTION public.update_conversation_last_message() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
  UPDATE public.conversations SET
    last_message = NEW.message_text,
    last_message_at = NEW.created_at,
    updated_at = now(),
    buyer_unread_count = CASE WHEN NEW.sender_id <> buyer_id THEN buyer_unread_count + 1 ELSE buyer_unread_count END,
    seller_unread_count = CASE WHEN NEW.sender_id <> seller_id THEN seller_unread_count + 1 ELSE seller_unread_count END
  WHERE id = NEW.conversation_id;
  RETURN NEW;
END $$;

CREATE OR REPLACE FUNCTION public.mark_messages_as_read(p_conversation_id uuid, p_user_id uuid) RETURNS void
LANGUAGE plpgsql AS $$
BEGIN
  UPDATE public.messages SET is_read = true, read_at = now()
  WHERE conversation_id = p_conversation_id AND sender_id <> p_user_id AND is_read = false;
  UPDATE public.conversations SET
    buyer_unread_count = CASE WHEN buyer_id = p_user_id THEN 0 ELSE buyer_unread_count END,
    seller_unread_count = CASE WHEN seller_id = p_user_id THEN 0 ELSE seller_unread_count END,
    updated_at = now()
  WHERE id = p_conversation_id;
END $$;

CREATE OR REPLACE FUNCTION public.update_user_rating() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
  UPDATE public.users SET
    rating = (SELECT avg(rating)::numeric(3,2) FROM public.reviews WHERE reviewed_user_id = NEW.reviewed_user_id),
    total_reviews = (SELECT count(*) FROM public.reviews WHERE reviewed_user_id = NEW.reviewed_user_id)
  WHERE id = NEW.reviewed_user_id;
  RETURN NEW;
END $$;

CREATE OR REPLACE FUNCTION public.increment_car_view_count() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
  UPDATE public.cars SET views_count = views_count + 1 WHERE id = NEW.car_id;
  RETURN NEW;
END $$;

CREATE OR REPLACE FUNCTION public.is_current_user_admin() RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
  SELECT EXISTS (SELECT 1 FROM public.users u WHERE u.id = auth.uid() AND (u.is_admin OR u.is_super_admin));
$$;

CREATE OR REPLACE FUNCTION public.require_car_approval_enabled() RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
  SELECT COALESCE((SELECT CASE
    WHEN value IS NULL THEN false
    WHEN jsonb_typeof(value) = 'boolean' THEN (value #>> '{}')::boolean
    WHEN jsonb_typeof(value) = 'string' THEN lower(value #>> '{}') = 'true'
    ELSE false END
  FROM public.app_settings WHERE key = 'require_car_approval' LIMIT 1), false);
$$;

CREATE OR REPLACE FUNCTION public.enforce_car_approval_workflow() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
BEGIN
  IF TG_OP = 'INSERT' THEN
    IF public.require_car_approval_enabled() THEN
      NEW.approval_status := 'pending'; NEW.approved_by := NULL; NEW.approved_at := NULL;
    ELSE NEW.approval_status := 'approved'; END IF;
    RETURN NEW;
  END IF;
  IF TG_OP = 'UPDATE' AND NOT public.is_current_user_admin() THEN
    NEW.approval_status := OLD.approval_status;
    NEW.approved_by := OLD.approved_by; NEW.approved_at := OLD.approved_at;
    NEW.rejected_by := OLD.rejected_by; NEW.rejected_at := OLD.rejected_at;
  END IF;
  RETURN NEW;
END $$;

CREATE OR REPLACE FUNCTION public.get_unread_notifications_count(p_user_id uuid) RETURNS integer
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
  SELECT count(*)::integer FROM public.notifications WHERE user_id = p_user_id AND read_at IS NULL;
$$;

CREATE OR REPLACE FUNCTION public.send_message_notification() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
DECLARE v_conversation public.conversations%ROWTYPE; v_recipient_id uuid; v_sender_name text;
BEGIN
  SELECT * INTO v_conversation FROM public.conversations WHERE id = NEW.conversation_id;
  v_recipient_id := CASE WHEN v_conversation.buyer_id = NEW.sender_id THEN v_conversation.seller_id ELSE v_conversation.buyer_id END;
  SELECT full_name INTO v_sender_name FROM public.users WHERE id = NEW.sender_id;
  INSERT INTO public.notifications(user_id,sender_id,title,body,type,data)
  VALUES (v_recipient_id,NEW.sender_id,'رسالة جديدة من ' || COALESCE(v_sender_name,'مستخدم'),left(NEW.message_text,100),'new_message',
    jsonb_build_object('conversation_id',NEW.conversation_id,'message_id',NEW.id,'action','open_chat'));
  RETURN NEW;
END $$;

CREATE OR REPLACE FUNCTION public.notify_favorites_on_price_change() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
BEGIN
  IF NEW.price IS DISTINCT FROM OLD.price THEN
    INSERT INTO public.notifications(user_id,sender_id,title,body,type,data)
    SELECT f.user_id,NEW.user_id,
      (CASE WHEN NEW.price < OLD.price THEN 'انخفاض سعر' ELSE 'تعديل سعر' END) || ' - ' || COALESCE(NEW.title,'سيارة'),
      'السعر تغير من ' || OLD.price::text || ' إلى ' || NEW.price::text,
      CASE WHEN NEW.price < OLD.price THEN 'price_drop' ELSE 'general' END,
      jsonb_build_object('car_id',NEW.id,'old_price',OLD.price,'new_price',NEW.price,'action','view_car')
    FROM public.favorites f WHERE f.car_id = NEW.id AND f.user_id IS DISTINCT FROM NEW.user_id;
  END IF;
  RETURN NEW;
END $$;

CREATE OR REPLACE FUNCTION public.notify_favorites_on_status_change() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
BEGIN
  IF NEW.status IS DISTINCT FROM OLD.status THEN
    INSERT INTO public.notifications(user_id,sender_id,title,body,type,data)
    SELECT f.user_id,NEW.user_id,'تحديث حالة السيارة - ' || COALESCE(NEW.title,'سيارة'),
      'تم تغيير الحالة إلى: ' || NEW.status,'general',
      jsonb_build_object('car_id',NEW.id,'status',NEW.status,'action','view_car')
    FROM public.favorites f WHERE f.car_id = NEW.id AND f.user_id IS DISTINCT FROM NEW.user_id;
  END IF;
  RETURN NEW;
END $$;

CREATE OR REPLACE VIEW public.orphan_car_image_objects AS
SELECT o.id,o.name,(storage.foldername(o.name))[1] AS user_id,(storage.foldername(o.name))[2] AS car_id,o.created_at,o.updated_at
FROM storage.objects o WHERE o.bucket_id = 'car-images'
AND array_length(storage.foldername(o.name),1) >= 3
AND NOT EXISTS (SELECT 1 FROM public.cars c WHERE c.id::text = (storage.foldername(o.name))[2]);

CREATE OR REPLACE VIEW public.hidden_car_image_objects AS
SELECT o.id,o.name,(storage.foldername(o.name))[1] AS user_id,(storage.foldername(o.name))[2] AS car_id,
  c.approval_status,c.status,o.created_at,o.updated_at
FROM storage.objects o LEFT JOIN public.cars c ON c.id::text = (storage.foldername(o.name))[2]
WHERE o.bucket_id = 'car-images' AND array_length(storage.foldername(o.name),1) >= 3
AND (c.id IS NULL OR COALESCE(c.approval_status,'approved') <> 'approved'
  OR lower(COALESCE(c.status,'')) NOT IN ('active','available'));

CREATE OR REPLACE FUNCTION public.fetch_orphan_car_image_objects()
RETURNS TABLE(name text,user_id text,car_id text,created_at timestamptz)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public,storage AS $$
BEGIN
  IF NOT public.is_current_user_admin() THEN RAISE EXCEPTION 'admin_only_action'; END IF;
  RETURN QUERY SELECT o.name,(storage.foldername(o.name))[1],(storage.foldername(o.name))[2],o.created_at
  FROM storage.objects o WHERE o.bucket_id='car-images'
  AND array_length(storage.foldername(o.name),1)>=3
  AND NOT EXISTS (SELECT 1 FROM public.cars c WHERE c.id::text=(storage.foldername(o.name))[2])
  ORDER BY o.created_at DESC;
END $$;

CREATE OR REPLACE FUNCTION public.fetch_hidden_car_image_objects(include_pending boolean DEFAULT false)
RETURNS TABLE(name text,user_id text,car_id text,approval_status text,status text,created_at timestamptz)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public,storage AS $$
BEGIN
  IF NOT public.is_current_user_admin() THEN RAISE EXCEPTION 'admin_only_action'; END IF;
  RETURN QUERY SELECT o.name,(storage.foldername(o.name))[1],(storage.foldername(o.name))[2],c.approval_status,c.status,o.created_at
  FROM storage.objects o LEFT JOIN public.cars c ON c.id::text=(storage.foldername(o.name))[2]
  WHERE o.bucket_id='car-images' AND array_length(storage.foldername(o.name),1)>=3
  AND (c.id IS NULL OR COALESCE(c.approval_status,'approved')<>'approved' OR lower(COALESCE(c.status,'')) NOT IN ('active','available'))
  AND (include_pending OR COALESCE(c.approval_status,'')<>'pending') ORDER BY o.created_at DESC;
END $$;

CREATE OR REPLACE FUNCTION public.get_car_stores_page(
  p_offset integer DEFAULT 0,p_limit integer DEFAULT 12,p_search text DEFAULT '',
  p_country text DEFAULT NULL,p_city text DEFAULT NULL,p_min_cars integer DEFAULT 1,
  p_dealers_only boolean DEFAULT false,p_sort text DEFAULT 'newest',p_hide_syria boolean DEFAULT false)
RETURNS TABLE(seller_id uuid,display_name text,avatar_url text,city text,country text,is_dealer boolean,
  cars_count bigint,preview_image_urls text[],latest_car_title text,latest_published_at timestamptz,total_count bigint)
LANGUAGE sql STABLE SECURITY INVOKER SET search_path=public AS $$
WITH grouped AS (
  SELECT c.user_id seller_id,COALESCE(NULLIF(trim(u.dealer_name),''),NULLIF(trim(u.full_name),''),'seller') display_name,
    NULLIF(trim(u.avatar_url),'') avatar_url,COALESCE(NULLIF(trim(u.city),''),(array_agg(NULLIF(trim(c.city),'') ORDER BY c.created_at DESC))[1]) city,
    COALESCE(NULLIF(trim(u.country),''),(array_agg(NULLIF(trim(c.country),'') ORDER BY c.created_at DESC))[1]) country,
    COALESCE(u.is_dealer,false) is_dealer,count(*) cars_count,
    (array_remove(array_agg(COALESCE(NULLIF(c.image_urls->>0,''),NULLIF(trim(c.main_image_url),'')) ORDER BY c.created_at DESC),NULL))[1:3] preview_image_urls,
    (array_agg(COALESCE(NULLIF(trim(c.title),''),NULLIF(trim(concat_ws(' ',c.year::text,c.brand,c.model)),'')) ORDER BY c.created_at DESC))[1] latest_car_title,
    max(c.created_at) latest_published_at
  FROM public.cars c LEFT JOIN public.users u ON u.id=c.user_id
  WHERE c.approval_status='approved' AND lower(COALESCE(c.status,'active')) IN ('active','available')
  GROUP BY c.user_id,u.dealer_name,u.full_name,u.avatar_url,u.city,u.country,u.is_dealer
), filtered AS (
  SELECT * FROM grouped WHERE cars_count>=greatest(COALESCE(p_min_cars,1),1)
  AND (COALESCE(trim(p_search),'')='' OR position(lower(trim(p_search)) IN lower(display_name))>0)
  AND (p_country IS NULL OR lower(country)=lower(p_country)) AND (p_city IS NULL OR lower(city)=lower(p_city))
  AND (NOT p_dealers_only OR is_dealer)
  AND (NOT p_hide_syria OR country IS NULL OR (upper(country) NOT IN ('SY','SYR','SYRIA') AND country NOT ILIKE '%syria%' AND country NOT LIKE '%سوريا%'))
), counted AS (SELECT filtered.*,count(*) OVER() total_count FROM filtered)
SELECT counted.* FROM counted ORDER BY
  CASE WHEN p_sort='cars_desc' THEN cars_count END DESC,
  CASE WHEN p_sort='cars_asc' THEN cars_count END ASC,
  CASE WHEN p_sort='name' THEN lower(display_name) END ASC,
  CASE WHEN p_sort='newest' THEN latest_published_at END DESC,latest_published_at DESC,seller_id
LIMIT least(greatest(COALESCE(p_limit,12),1),50) OFFSET greatest(COALESCE(p_offset,0),0);
$$;

CREATE TRIGGER update_users_updated_at BEFORE UPDATE ON public.users FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();
CREATE TRIGGER update_cars_updated_at BEFORE UPDATE ON public.cars FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();
CREATE TRIGGER update_conversations_updated_at BEFORE UPDATE ON public.conversations FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();
CREATE TRIGGER update_favorites_updated_at_trigger BEFORE UPDATE ON public.favorites FOR EACH ROW EXECUTE FUNCTION public.update_favorites_updated_at();
CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.notifications FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();
CREATE TRIGGER update_user_rating_trigger AFTER INSERT OR UPDATE ON public.reviews FOR EACH ROW EXECUTE FUNCTION public.update_user_rating();
CREATE TRIGGER increment_car_views AFTER INSERT ON public.car_views FOR EACH ROW EXECUTE FUNCTION public.increment_car_view_count();
CREATE TRIGGER trigger_update_conversation_on_new_message AFTER INSERT ON public.messages FOR EACH ROW EXECUTE FUNCTION public.update_conversation_last_message();
CREATE TRIGGER trigger_send_message_notification AFTER INSERT ON public.messages FOR EACH ROW WHEN (NEW.message_type='text') EXECUTE FUNCTION public.send_message_notification();
CREATE TRIGGER tr_notify_price_change AFTER UPDATE OF price ON public.cars FOR EACH ROW WHEN (OLD.price IS DISTINCT FROM NEW.price) EXECUTE FUNCTION public.notify_favorites_on_price_change();
CREATE TRIGGER tr_notify_status_change AFTER UPDATE OF status ON public.cars FOR EACH ROW WHEN (OLD.status IS DISTINCT FROM NEW.status) EXECUTE FUNCTION public.notify_favorites_on_status_change();
CREATE TRIGGER tr_enforce_car_approval_workflow BEFORE INSERT OR UPDATE ON public.cars FOR EACH ROW EXECUTE FUNCTION public.enforce_car_approval_workflow();

ALTER PUBLICATION supabase_realtime ADD TABLE public.messages;
ALTER PUBLICATION supabase_realtime ADD TABLE public.conversations;
ALTER PUBLICATION supabase_realtime ADD TABLE public.notifications;

REVOKE EXECUTE ON FUNCTION public.get_car_stores_page(integer,integer,text,text,text,integer,boolean,text,boolean) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_car_stores_page(integer,integer,text,text,text,integer,boolean,text,boolean) TO anon,authenticated;
GRANT EXECUTE ON FUNCTION public.fetch_orphan_car_image_objects() TO authenticated;
GRANT EXECUTE ON FUNCTION public.fetch_hidden_car_image_objects(boolean) TO authenticated;

-- Storage bucket definitions (configuration only; object files are excluded):
-- user-avatars: public, path {user_id}/{avatar_filename}
-- car-images: public, path {user_id}/{car_id}/{image_filename}
-- chat-attachments: private, path {user_id}/{conversation_id}/{attachment_filename}
-- uploads: public app dependency, path ads/{uuid}.{extension}; repository has no bucket DDL.

CREATE POLICY "user-avatars public read" ON storage.objects FOR SELECT TO public USING (bucket_id='user-avatars');
CREATE POLICY "user-avatars authenticated upload" ON storage.objects FOR INSERT TO authenticated WITH CHECK (bucket_id='user-avatars' AND (storage.foldername(name))[1]=auth.uid()::text);
CREATE POLICY "user-avatars owner update" ON storage.objects FOR UPDATE TO authenticated USING (bucket_id='user-avatars' AND (storage.foldername(name))[1]=auth.uid()::text);
CREATE POLICY "user-avatars owner delete" ON storage.objects FOR DELETE TO authenticated USING (bucket_id='user-avatars' AND (storage.foldername(name))[1]=auth.uid()::text);
CREATE POLICY "car-images public read" ON storage.objects FOR SELECT TO public USING (bucket_id='car-images');
CREATE POLICY "car-images authenticated upload" ON storage.objects FOR INSERT TO authenticated WITH CHECK (bucket_id='car-images' AND (storage.foldername(name))[1]=auth.uid()::text);
CREATE POLICY "car-images owner update" ON storage.objects FOR UPDATE TO authenticated USING (bucket_id='car-images' AND (storage.foldername(name))[1]=auth.uid()::text);
CREATE POLICY "car-images owner delete" ON storage.objects FOR DELETE TO authenticated USING (bucket_id='car-images' AND (storage.foldername(name))[1]=auth.uid()::text);
CREATE POLICY "car-images admin delete" ON storage.objects FOR DELETE TO authenticated USING (bucket_id='car-images' AND public.is_current_user_admin());
CREATE POLICY "chat-attachments public read" ON storage.objects FOR SELECT TO public USING (bucket_id='chat-attachments');
CREATE POLICY "chat-attachments authenticated upload" ON storage.objects FOR INSERT TO authenticated WITH CHECK (bucket_id='chat-attachments' AND (storage.foldername(name))[1]=auth.uid()::text);
CREATE POLICY "chat-attachments participants access" ON storage.objects FOR SELECT TO authenticated USING (bucket_id='chat-attachments');
