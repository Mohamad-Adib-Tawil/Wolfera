-- Server-side aggregation and pagination for the Car Stores page.
-- This avoids downloading every car and grouping sellers on the device.

CREATE INDEX IF NOT EXISTS idx_cars_store_directory
  ON public.cars (approval_status, status, user_id, created_at DESC);

CREATE INDEX IF NOT EXISTS idx_users_store_location
  ON public.users (lower(country), lower(city));

CREATE OR REPLACE FUNCTION public.get_car_stores_page(
  p_offset integer DEFAULT 0,
  p_limit integer DEFAULT 12,
  p_search text DEFAULT '',
  p_country text DEFAULT NULL,
  p_city text DEFAULT NULL,
  p_min_cars integer DEFAULT 1,
  p_dealers_only boolean DEFAULT false,
  p_sort text DEFAULT 'newest',
  p_hide_syria boolean DEFAULT false
)
RETURNS TABLE (
  seller_id uuid,
  display_name text,
  avatar_url text,
  city text,
  country text,
  is_dealer boolean,
  cars_count bigint,
  preview_image_urls text[],
  latest_car_title text,
  latest_published_at timestamptz,
  total_count bigint
)
LANGUAGE sql
STABLE
SECURITY INVOKER
SET search_path = public
AS $$
  WITH grouped_stores AS (
    SELECT
      c.user_id AS seller_id,
      COALESCE(
        NULLIF(trim(u.dealer_name), ''),
        NULLIF(trim(u.full_name), ''),
        'seller'
      ) AS display_name,
      NULLIF(trim(u.avatar_url), '') AS avatar_url,
      COALESCE(
        NULLIF(trim(u.city), ''),
        (array_agg(NULLIF(trim(c.city), '') ORDER BY c.created_at DESC))[1]
      ) AS city,
      COALESCE(
        NULLIF(trim(u.country), ''),
        (array_agg(NULLIF(trim(c.country), '') ORDER BY c.created_at DESC))[1]
      ) AS country,
      COALESCE(u.is_dealer, false) AS is_dealer,
      count(*) AS cars_count,
      (
        array_remove(
          array_agg(
            COALESCE(
              NULLIF(c.image_urls ->> 0, ''),
              NULLIF(trim(c.main_image_url), '')
            )
            ORDER BY c.created_at DESC
          ),
          NULL
        )
      )[1:3] AS preview_image_urls,
      (
        array_agg(
          COALESCE(
            NULLIF(trim(c.title), ''),
            NULLIF(
              trim(concat_ws(' ', c.year::text, c.brand, c.model)),
              ''
            )
          )
          ORDER BY c.created_at DESC
        )
      )[1] AS latest_car_title,
      max(c.created_at) AS latest_published_at
    FROM public.cars c
    LEFT JOIN public.users u ON u.id = c.user_id
    WHERE c.approval_status = 'approved'
      AND lower(COALESCE(c.status, 'active')) IN ('active', 'available')
    GROUP BY
      c.user_id,
      u.dealer_name,
      u.full_name,
      u.avatar_url,
      u.city,
      u.country,
      u.is_dealer
  ),
  filtered_stores AS (
    SELECT grouped_stores.*
    FROM grouped_stores
    WHERE cars_count >= greatest(COALESCE(p_min_cars, 1), 1)
      AND (
        COALESCE(trim(p_search), '') = ''
        OR position(lower(trim(p_search)) IN lower(display_name)) > 0
      )
      AND (
        p_country IS NULL
        OR lower(country) = lower(p_country)
      )
      AND (
        p_city IS NULL
        OR lower(city) = lower(p_city)
      )
      AND (NOT p_dealers_only OR is_dealer)
      AND (
        NOT p_hide_syria
        OR country IS NULL
        OR (
          upper(country) NOT IN ('SY', 'SYR', 'SYRIA')
          AND country NOT ILIKE '%syria%'
          AND country NOT LIKE '%سوريا%'
        )
      )
  ),
  counted_stores AS (
    SELECT filtered_stores.*, count(*) OVER () AS total_count
    FROM filtered_stores
  )
  SELECT
    counted_stores.seller_id,
    counted_stores.display_name,
    counted_stores.avatar_url,
    counted_stores.city,
    counted_stores.country,
    counted_stores.is_dealer,
    counted_stores.cars_count,
    counted_stores.preview_image_urls,
    counted_stores.latest_car_title,
    counted_stores.latest_published_at,
    counted_stores.total_count
  FROM counted_stores
  ORDER BY
    CASE WHEN p_sort = 'cars_desc' THEN cars_count END DESC,
    CASE WHEN p_sort = 'cars_asc' THEN cars_count END ASC,
    CASE WHEN p_sort = 'name' THEN lower(display_name) END ASC,
    CASE WHEN p_sort = 'newest' THEN latest_published_at END DESC,
    latest_published_at DESC,
    seller_id
  LIMIT least(greatest(COALESCE(p_limit, 12), 1), 50)
  OFFSET greatest(COALESCE(p_offset, 0), 0);
$$;

REVOKE EXECUTE ON FUNCTION public.get_car_stores_page(
  integer,
  integer,
  text,
  text,
  text,
  integer,
  boolean,
  text,
  boolean
) FROM PUBLIC;

GRANT EXECUTE ON FUNCTION public.get_car_stores_page(
  integer,
  integer,
  text,
  text,
  text,
  integer,
  boolean,
  text,
  boolean
) TO anon, authenticated;
