-- ============================================================================
-- VYBE Streaming Platform — PostgreSQL Production Schema (v1)
-- ============================================================================
-- Compatible with PostgreSQL 15+
-- Entities (22):
--   users, profiles, creators, contents, movies, series, episodes,
--   media_assets, genres, content_genres, cast_members, channels, playlists,
--   watch_history, favorites, subscriptions, transactions, advertisements,
--   licenses, notifications, reports, audit_logs
-- ============================================================================

CREATE EXTENSION IF NOT EXISTS pgcrypto;
CREATE EXTENSION IF NOT EXISTS pg_trgm;

-- Shared updated_at trigger function
CREATE OR REPLACE FUNCTION set_updated_at()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- ============================================================================
-- 1. USERS
-- ============================================================================
CREATE TABLE IF NOT EXISTS users (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  email TEXT NOT NULL UNIQUE,
  phone TEXT UNIQUE,
  password_hash TEXT NOT NULL,
  full_name TEXT NOT NULL,
  role TEXT NOT NULL DEFAULT 'user'
    CHECK (role IN ('user', 'creator', 'moderator', 'admin', 'super_admin')),
  status TEXT NOT NULL DEFAULT 'active'
    CHECK (status IN ('active', 'suspended', 'banned', 'deleted')),
  country_code CHAR(2) NOT NULL DEFAULT 'CI',
  preferred_language TEXT NOT NULL DEFAULT 'fr',
  email_verified BOOLEAN NOT NULL DEFAULT FALSE,
  phone_verified BOOLEAN NOT NULL DEFAULT FALSE,
  mfa_enabled BOOLEAN NOT NULL DEFAULT FALSE,
  last_login_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_users_role ON users (role);
CREATE INDEX IF NOT EXISTS idx_users_status ON users (status);
CREATE INDEX IF NOT EXISTS idx_users_created_at ON users (created_at DESC);

CREATE TRIGGER trg_users_updated_at
  BEFORE UPDATE ON users
  FOR EACH ROW EXECUTE FUNCTION set_updated_at();

-- ============================================================================
-- 2. PROFILES
-- ============================================================================
CREATE TABLE IF NOT EXISTS profiles (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES users (id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  avatar_url TEXT,
  is_kids BOOLEAN NOT NULL DEFAULT FALSE,
  maturity_rating TEXT NOT NULL DEFAULT '16+'
    CHECK (maturity_rating IN ('TP', '7+', '12+', '16+', '18+')),
  pin_hash TEXT,
  language TEXT NOT NULL DEFAULT 'fr',
  autoplay_next BOOLEAN NOT NULL DEFAULT TRUE,
  autoplay_previews BOOLEAN NOT NULL DEFAULT TRUE,
  default_quality TEXT NOT NULL DEFAULT 'auto'
    CHECK (default_quality IN ('auto', '360p', '480p', '720p', '1080p', '4k')),
  is_default BOOLEAN NOT NULL DEFAULT FALSE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (user_id, name)
);

CREATE INDEX IF NOT EXISTS idx_profiles_user_id ON profiles (user_id);

CREATE TRIGGER trg_profiles_updated_at
  BEFORE UPDATE ON profiles
  FOR EACH ROW EXECUTE FUNCTION set_updated_at();

-- ============================================================================
-- 3. CREATORS
-- ============================================================================
CREATE TABLE IF NOT EXISTS creators (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID UNIQUE REFERENCES users (id) ON DELETE SET NULL,
  studio_name TEXT NOT NULL,
  slug TEXT NOT NULL UNIQUE,
  bio TEXT,
  logo_url TEXT,
  banner_url TEXT,
  country_code CHAR(2) NOT NULL DEFAULT 'CI',
  payout_method TEXT NOT NULL DEFAULT 'mobile_money'
    CHECK (payout_method IN ('mobile_money', 'wave', 'bank_transfer')),
  payout_details JSONB NOT NULL DEFAULT '{}'::jsonb,
  revenue_share_pct NUMERIC(5, 2) NOT NULL DEFAULT 70.00
    CHECK (revenue_share_pct >= 0 AND revenue_share_pct <= 100),
  verification_status TEXT NOT NULL DEFAULT 'pending'
    CHECK (verification_status IN ('pending', 'verified', 'rejected', 'suspended')),
  verified_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_creators_verification_status ON creators (verification_status);
CREATE INDEX IF NOT EXISTS idx_creators_country_code ON creators (country_code);

CREATE TRIGGER trg_creators_updated_at
  BEFORE UPDATE ON creators
  FOR EACH ROW EXECUTE FUNCTION set_updated_at();

-- ============================================================================
-- 4. CONTENTS (Base Catalog Entity)
-- ============================================================================
CREATE TABLE IF NOT EXISTS contents (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  creator_id UUID REFERENCES creators (id) ON DELETE SET NULL,
  content_type TEXT NOT NULL
    CHECK (content_type IN ('movie', 'series', 'short', 'documentary', 'live_replay')),
  slug TEXT NOT NULL UNIQUE,
  title TEXT NOT NULL,
  original_title TEXT,
  synopsis TEXT,
  tagline TEXT,
  release_year SMALLINT CHECK (release_year BETWEEN 1900 AND 2100),
  maturity_rating TEXT NOT NULL DEFAULT '12+'
    CHECK (maturity_rating IN ('TP', '7+', '12+', '16+', '18+')),
  original_language TEXT NOT NULL DEFAULT 'fr',
  country_of_origin CHAR(2),
  poster_url TEXT,
  backdrop_url TEXT,
  trailer_url TEXT,
  imdb_id TEXT,
  tmdb_id INTEGER,
  rating_avg NUMERIC(3, 2) NOT NULL DEFAULT 0.00 CHECK (rating_avg >= 0 AND rating_avg <= 10),
  views_count BIGINT NOT NULL DEFAULT 0 CHECK (views_count >= 0),
  is_original BOOLEAN NOT NULL DEFAULT FALSE,
  is_featured BOOLEAN NOT NULL DEFAULT FALSE,
  is_premium BOOLEAN NOT NULL DEFAULT TRUE,
  status TEXT NOT NULL DEFAULT 'draft'
    CHECK (status IN ('draft', 'in_review', 'published', 'archived', 'blocked')),
  published_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_contents_type_status ON contents (content_type, status);
CREATE INDEX IF NOT EXISTS idx_contents_creator_id ON contents (creator_id);
CREATE INDEX IF NOT EXISTS idx_contents_featured ON contents (is_featured, published_at DESC)
  WHERE status = 'published';
CREATE INDEX IF NOT EXISTS idx_contents_views_count ON contents (views_count DESC)
  WHERE status = 'published';
CREATE INDEX IF NOT EXISTS idx_contents_title_trgm ON contents USING GIN (title gin_trgm_ops);
CREATE INDEX IF NOT EXISTS idx_contents_release_year ON contents (release_year DESC);

CREATE TRIGGER trg_contents_updated_at
  BEFORE UPDATE ON contents
  FOR EACH ROW EXECUTE FUNCTION set_updated_at();

-- ============================================================================
-- 5. MOVIES (1:1 Specialization of contents)
-- ============================================================================
CREATE TABLE IF NOT EXISTS movies (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  content_id UUID NOT NULL UNIQUE REFERENCES contents (id) ON DELETE CASCADE,
  duration_seconds INTEGER NOT NULL CHECK (duration_seconds > 0),
  director TEXT,
  production_company TEXT,
  budget_xof BIGINT CHECK (budget_xof >= 0),
  box_office_xof BIGINT CHECK (box_office_xof >= 0),
  release_date DATE,
  has_4k BOOLEAN NOT NULL DEFAULT FALSE,
  has_hdr BOOLEAN NOT NULL DEFAULT FALSE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_movies_release_date ON movies (release_date DESC);

CREATE TRIGGER trg_movies_updated_at
  BEFORE UPDATE ON movies
  FOR EACH ROW EXECUTE FUNCTION set_updated_at();

-- ============================================================================
-- 6. SERIES (1:1 Specialization of contents)
-- ============================================================================
CREATE TABLE IF NOT EXISTS series (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  content_id UUID NOT NULL UNIQUE REFERENCES contents (id) ON DELETE CASCADE,
  seasons_count SMALLINT NOT NULL DEFAULT 1 CHECK (seasons_count >= 1),
  episodes_count INTEGER NOT NULL DEFAULT 0 CHECK (episodes_count >= 0),
  showrunner TEXT,
  airing_status TEXT NOT NULL DEFAULT 'ongoing'
    CHECK (airing_status IN ('ongoing', 'completed', 'hiatus', 'cancelled')),
  first_air_date DATE,
  last_air_date DATE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_series_airing_status ON series (airing_status);

CREATE TRIGGER trg_series_updated_at
  BEFORE UPDATE ON series
  FOR EACH ROW EXECUTE FUNCTION set_updated_at();

-- ============================================================================
-- 7. EPISODES
-- ============================================================================
CREATE TABLE IF NOT EXISTS episodes (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  series_id UUID NOT NULL REFERENCES series (id) ON DELETE CASCADE,
  season_number SMALLINT NOT NULL CHECK (season_number >= 1),
  episode_number SMALLINT NOT NULL CHECK (episode_number >= 1),
  title TEXT NOT NULL,
  synopsis TEXT,
  duration_seconds INTEGER NOT NULL CHECK (duration_seconds > 0),
  thumbnail_url TEXT,
  intro_start_sec INTEGER CHECK (intro_start_sec >= 0),
  intro_end_sec INTEGER CHECK (intro_end_sec >= 0),
  credits_start_sec INTEGER CHECK (credits_start_sec >= 0),
  air_date DATE,
  is_published BOOLEAN NOT NULL DEFAULT FALSE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (series_id, season_number, episode_number)
);

CREATE INDEX IF NOT EXISTS idx_episodes_series_season ON episodes (series_id, season_number, episode_number);
CREATE INDEX IF NOT EXISTS idx_episodes_published ON episodes (series_id, is_published);

CREATE TRIGGER trg_episodes_updated_at
  BEFORE UPDATE ON episodes
  FOR EACH ROW EXECUTE FUNCTION set_updated_at();

-- ============================================================================
-- 8. MEDIA ASSETS (HLS/DASH manifests, audio tracks, subtitles, thumbnails)
-- ============================================================================
CREATE TABLE IF NOT EXISTS media_assets (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  content_id UUID NOT NULL REFERENCES contents (id) ON DELETE CASCADE,
  episode_id UUID REFERENCES episodes (id) ON DELETE CASCADE,
  asset_type TEXT NOT NULL
    CHECK (asset_type IN ('hls_master', 'dash_manifest', 'mp4_download', 'trailer', 'subtitle', 'audio_track', 'thumbnail_sprite')),
  storage_provider TEXT NOT NULL DEFAULT 's3'
    CHECK (storage_provider IN ('s3', 'r2', 'gcs', 'cdn_mirror', 'external')),
  url TEXT NOT NULL,
  backup_url TEXT,
  resolution TEXT CHECK (resolution IN ('360p', '480p', '720p', '1080p', '4k', 'adaptive')),
  bitrate_kbps INTEGER CHECK (bitrate_kbps > 0),
  codec TEXT,
  language TEXT NOT NULL DEFAULT 'fr',
  file_size_bytes BIGINT CHECK (file_size_bytes >= 0),
  checksum_sha256 TEXT,
  drm_scheme TEXT NOT NULL DEFAULT 'none'
    CHECK (drm_scheme IN ('none', 'widevine', 'fairplay', 'playready', 'aes128')),
  is_downloadable BOOLEAN NOT NULL DEFAULT FALSE,
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_media_assets_content_id ON media_assets (content_id, asset_type)
  WHERE is_active = TRUE;
CREATE INDEX IF NOT EXISTS idx_media_assets_episode_id ON media_assets (episode_id, asset_type)
  WHERE episode_id IS NOT NULL AND is_active = TRUE;

CREATE TRIGGER trg_media_assets_updated_at
  BEFORE UPDATE ON media_assets
  FOR EACH ROW EXECUTE FUNCTION set_updated_at();

-- ============================================================================
-- 9. GENRES
-- ============================================================================
CREATE TABLE IF NOT EXISTS genres (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT NOT NULL UNIQUE,
  slug TEXT NOT NULL UNIQUE,
  description TEXT,
  icon_name TEXT,
  display_order SMALLINT NOT NULL DEFAULT 0,
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_genres_display_order ON genres (display_order ASC)
  WHERE is_active = TRUE;

CREATE TRIGGER trg_genres_updated_at
  BEFORE UPDATE ON genres
  FOR EACH ROW EXECUTE FUNCTION set_updated_at();

-- ============================================================================
-- 10. CONTENT_GENRES (M:N Join Table)
-- ============================================================================
CREATE TABLE IF NOT EXISTS content_genres (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  content_id UUID NOT NULL REFERENCES contents (id) ON DELETE CASCADE,
  genre_id UUID NOT NULL REFERENCES genres (id) ON DELETE CASCADE,
  is_primary BOOLEAN NOT NULL DEFAULT FALSE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (content_id, genre_id)
);

CREATE INDEX IF NOT EXISTS idx_content_genres_genre_id ON content_genres (genre_id, content_id);
CREATE INDEX IF NOT EXISTS idx_content_genres_content_id ON content_genres (content_id);

-- ============================================================================
-- 11. CAST_MEMBERS
-- ============================================================================
CREATE TABLE IF NOT EXISTS cast_members (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  content_id UUID NOT NULL REFERENCES contents (id) ON DELETE CASCADE,
  person_name TEXT NOT NULL,
  role_type TEXT NOT NULL DEFAULT 'actor'
    CHECK (role_type IN ('actor', 'director', 'writer', 'producer', 'composer', 'host')),
  character_name TEXT,
  photo_url TEXT,
  billing_order SMALLINT NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_cast_members_content_id ON cast_members (content_id, billing_order ASC);
CREATE INDEX IF NOT EXISTS idx_cast_members_person_name_trgm ON cast_members USING GIN (person_name gin_trgm_ops);

CREATE TRIGGER trg_cast_members_updated_at
  BEFORE UPDATE ON cast_members
  FOR EACH ROW EXECUTE FUNCTION set_updated_at();

-- ============================================================================
-- 12. CHANNELS (Live TV / FAST / Creator Live Streams)
-- ============================================================================
CREATE TABLE IF NOT EXISTS channels (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  creator_id UUID REFERENCES creators (id) ON DELETE SET NULL,
  name TEXT NOT NULL,
  slug TEXT NOT NULL UNIQUE,
  description TEXT,
  category TEXT NOT NULL DEFAULT 'general'
    CHECK (category IN ('general', 'cinema', 'sports', 'news', 'music', 'kids', 'culture', 'creator')),
  logo_url TEXT,
  banner_url TEXT,
  stream_url TEXT NOT NULL,
  backup_stream_url TEXT,
  country_code CHAR(2) NOT NULL DEFAULT 'CI',
  language TEXT NOT NULL DEFAULT 'fr',
  channel_number SMALLINT UNIQUE,
  is_premium BOOLEAN NOT NULL DEFAULT FALSE,
  is_live BOOLEAN NOT NULL DEFAULT TRUE,
  epg_metadata JSONB NOT NULL DEFAULT '{}'::jsonb,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_channels_category_live ON channels (category, is_live);
CREATE INDEX IF NOT EXISTS idx_channels_country ON channels (country_code);

CREATE TRIGGER trg_channels_updated_at
  BEFORE UPDATE ON channels
  FOR EACH ROW EXECUTE FUNCTION set_updated_at();

-- ============================================================================
-- 13. PLAYLISTS (Editorial Collections & User Playlists)
-- ============================================================================
CREATE TABLE IF NOT EXISTS playlists (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID REFERENCES users (id) ON DELETE CASCADE,
  profile_id UUID REFERENCES profiles (id) ON DELETE CASCADE,
  channel_id UUID REFERENCES channels (id) ON DELETE SET NULL,
  title TEXT NOT NULL,
  slug TEXT UNIQUE,
  description TEXT,
  cover_url TEXT,
  is_editorial BOOLEAN NOT NULL DEFAULT FALSE,
  visibility TEXT NOT NULL DEFAULT 'private'
    CHECK (visibility IN ('private', 'unlisted', 'public')),
  display_order SMALLINT NOT NULL DEFAULT 0,
  items JSONB NOT NULL DEFAULT '[]'::jsonb,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_playlists_profile_id ON playlists (profile_id);
CREATE INDEX IF NOT EXISTS idx_playlists_editorial ON playlists (is_editorial, display_order ASC)
  WHERE is_editorial = TRUE;
CREATE INDEX IF NOT EXISTS idx_playlists_items_gin ON playlists USING GIN (items);

CREATE TRIGGER trg_playlists_updated_at
  BEFORE UPDATE ON playlists
  FOR EACH ROW EXECUTE FUNCTION set_updated_at();

-- ============================================================================
-- 14. WATCH_HISTORY (Playback Progress & Continue Watching)
-- ============================================================================
CREATE TABLE IF NOT EXISTS watch_history (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES users (id) ON DELETE CASCADE,
  profile_id UUID NOT NULL REFERENCES profiles (id) ON DELETE CASCADE,
  content_id UUID NOT NULL REFERENCES contents (id) ON DELETE CASCADE,
  episode_id UUID REFERENCES episodes (id) ON DELETE CASCADE,
  position_seconds INTEGER NOT NULL DEFAULT 0 CHECK (position_seconds >= 0),
  duration_seconds INTEGER NOT NULL DEFAULT 0 CHECK (duration_seconds >= 0),
  progress_pct NUMERIC(5, 2) GENERATED ALWAYS AS (
    CASE
      WHEN duration_seconds > 0 THEN LEAST(100.00, ROUND((position_seconds::numeric / duration_seconds::numeric) * 100, 2))
      ELSE 0.00
    END
  ) STORED,
  completed BOOLEAN NOT NULL DEFAULT FALSE,
  device_type TEXT,
  last_watched_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE UNIQUE INDEX IF NOT EXISTS uq_watch_history_profile_movie
  ON watch_history (profile_id, content_id)
  WHERE episode_id IS NULL;

CREATE UNIQUE INDEX IF NOT EXISTS uq_watch_history_profile_episode
  ON watch_history (profile_id, content_id, episode_id)
  WHERE episode_id IS NOT NULL;

CREATE INDEX IF NOT EXISTS idx_watch_history_continue
  ON watch_history (profile_id, last_watched_at DESC)
  WHERE completed = FALSE;

CREATE INDEX IF NOT EXISTS idx_watch_history_user_id ON watch_history (user_id, last_watched_at DESC);

CREATE TRIGGER trg_watch_history_updated_at
  BEFORE UPDATE ON watch_history
  FOR EACH ROW EXECUTE FUNCTION set_updated_at();

-- ============================================================================
-- 15. FAVORITES (My List / Watchlist)
-- ============================================================================
CREATE TABLE IF NOT EXISTS favorites (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES users (id) ON DELETE CASCADE,
  profile_id UUID NOT NULL REFERENCES profiles (id) ON DELETE CASCADE,
  content_id UUID NOT NULL REFERENCES contents (id) ON DELETE CASCADE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (profile_id, content_id)
);

CREATE INDEX IF NOT EXISTS idx_favorites_profile_created ON favorites (profile_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_favorites_content_id ON favorites (content_id);

-- ============================================================================
-- 16. SUBSCRIPTIONS (FCFA XOF Plans: 500 / 1000 / 1500)
-- ============================================================================
CREATE TABLE IF NOT EXISTS subscriptions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES users (id) ON DELETE CASCADE,
  plan_code TEXT NOT NULL
    CHECK (plan_code IN ('essentiel', 'essentiel_pub', 'standard', 'famille', 'premium')),
  amount_xof INTEGER NOT NULL CHECK (amount_xof >= 0),
  currency CHAR(3) NOT NULL DEFAULT 'XOF',
  billing_cycle TEXT NOT NULL DEFAULT 'monthly'
    CHECK (billing_cycle IN ('weekly', 'monthly', 'quarterly', 'yearly')),
  max_screens SMALLINT NOT NULL DEFAULT 1 CHECK (max_screens >= 1),
  max_quality TEXT NOT NULL DEFAULT '720p'
    CHECK (max_quality IN ('480p', '720p', '1080p', '4k')),
  ads_enabled BOOLEAN NOT NULL DEFAULT FALSE,
  status TEXT NOT NULL DEFAULT 'pending'
    CHECK (status IN ('pending', 'trialing', 'active', 'past_due', 'cancelled', 'expired')),
  auto_renew BOOLEAN NOT NULL DEFAULT TRUE,
  current_period_start TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  current_period_end TIMESTAMPTZ NOT NULL,
  cancelled_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_subscriptions_user_status ON subscriptions (user_id, status);
CREATE INDEX IF NOT EXISTS idx_subscriptions_period_end ON subscriptions (current_period_end)
  WHERE status = 'active';

CREATE TRIGGER trg_subscriptions_updated_at
  BEFORE UPDATE ON subscriptions
  FOR EACH ROW EXECUTE FUNCTION set_updated_at();

-- ============================================================================
-- 17. TRANSACTIONS (GeniusPay: Orange Money, MTN MoMo, Wave, Visa, Mastercard)
-- ============================================================================
CREATE TABLE IF NOT EXISTS transactions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES users (id) ON DELETE RESTRICT,
  subscription_id UUID REFERENCES subscriptions (id) ON DELETE SET NULL,
  reference TEXT NOT NULL UNIQUE,
  provider TEXT NOT NULL DEFAULT 'geniuspay'
    CHECK (provider IN ('geniuspay', 'manual', 'voucher')),
  provider_transaction_id TEXT,
  payment_method TEXT
    CHECK (payment_method IN ('orange_money', 'mtn_momo', 'wave', 'visa', 'mastercard', 'other')),
  amount_xof INTEGER NOT NULL CHECK (amount_xof >= 100),
  currency CHAR(3) NOT NULL DEFAULT 'XOF',
  status TEXT NOT NULL DEFAULT 'initiated'
    CHECK (status IN ('initiated', 'pending', 'succeeded', 'failed', 'refunded', 'cancelled')),
  customer_email TEXT,
  customer_phone TEXT,
  webhook_verified BOOLEAN NOT NULL DEFAULT FALSE,
  metadata JSONB NOT NULL DEFAULT '{}'::jsonb,
  paid_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_transactions_user_created ON transactions (user_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_transactions_subscription_id ON transactions (subscription_id);
CREATE INDEX IF NOT EXISTS idx_transactions_status ON transactions (status, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_transactions_provider_tx ON transactions (provider_transaction_id)
  WHERE provider_transaction_id IS NOT NULL;

CREATE TRIGGER trg_transactions_updated_at
  BEFORE UPDATE ON transactions
  FOR EACH ROW EXECUTE FUNCTION set_updated_at();

-- ============================================================================
-- 18. ADVERTISEMENTS (AVOD / Sponsoring / Pre-roll / Mid-roll)
-- ============================================================================
CREATE TABLE IF NOT EXISTS advertisements (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  advertiser_name TEXT NOT NULL,
  campaign_name TEXT NOT NULL,
  placement TEXT NOT NULL
    CHECK (placement IN ('pre_roll', 'mid_roll', 'post_roll', 'home_banner', 'pause_overlay', 'live_squeezeback')),
  media_url TEXT NOT NULL,
  click_through_url TEXT,
  duration_seconds SMALLINT CHECK (duration_seconds > 0),
  skippable_after_sec SMALLINT CHECK (skippable_after_sec >= 0),
  target_content_id UUID REFERENCES contents (id) ON DELETE SET NULL,
  target_channel_id UUID REFERENCES channels (id) ON DELETE SET NULL,
  targeting_rules JSONB NOT NULL DEFAULT '{}'::jsonb,
  cpm_xof INTEGER NOT NULL DEFAULT 0 CHECK (cpm_xof >= 0),
  budget_xof BIGINT NOT NULL DEFAULT 0 CHECK (budget_xof >= 0),
  impressions_count BIGINT NOT NULL DEFAULT 0 CHECK (impressions_count >= 0),
  clicks_count BIGINT NOT NULL DEFAULT 0 CHECK (clicks_count >= 0),
  status TEXT NOT NULL DEFAULT 'draft'
    CHECK (status IN ('draft', 'active', 'paused', 'completed', 'archived')),
  starts_at TIMESTAMPTZ NOT NULL,
  ends_at TIMESTAMPTZ NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  CHECK (ends_at > starts_at)
);

CREATE INDEX IF NOT EXISTS idx_advertisements_active_window
  ON advertisements (placement, starts_at, ends_at)
  WHERE status = 'active';

CREATE TRIGGER trg_advertisements_updated_at
  BEFORE UPDATE ON advertisements
  FOR EACH ROW EXECUTE FUNCTION set_updated_at();

-- ============================================================================
-- 19. LICENSES (Rights Management & Territory Windows)
-- ============================================================================
CREATE TABLE IF NOT EXISTS licenses (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  content_id UUID NOT NULL REFERENCES contents (id) ON DELETE CASCADE,
  creator_id UUID REFERENCES creators (id) ON DELETE SET NULL,
  licensor_name TEXT NOT NULL,
  contract_reference TEXT NOT NULL UNIQUE,
  license_type TEXT NOT NULL DEFAULT 'non_exclusive'
    CHECK (license_type IN ('exclusive', 'non_exclusive', 'original', 'svod', 'avod', 'tvod')),
  territories TEXT[] NOT NULL DEFAULT ARRAY['CI', 'SN', 'BF', 'ML', 'TG', 'BJ', 'CM', 'FR'],
  starts_at TIMESTAMPTZ NOT NULL,
  expires_at TIMESTAMPTZ NOT NULL,
  fee_xof BIGINT NOT NULL DEFAULT 0 CHECK (fee_xof >= 0),
  royalty_pct NUMERIC(5, 2) NOT NULL DEFAULT 0.00 CHECK (royalty_pct >= 0 AND royalty_pct <= 100),
  download_allowed BOOLEAN NOT NULL DEFAULT TRUE,
  status TEXT NOT NULL DEFAULT 'active'
    CHECK (status IN ('draft', 'active', 'expiring_soon', 'expired', 'terminated')),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  CHECK (expires_at > starts_at)
);

CREATE INDEX IF NOT EXISTS idx_licenses_content_status ON licenses (content_id, status);
CREATE INDEX IF NOT EXISTS idx_licenses_expires_at ON licenses (expires_at ASC)
  WHERE status = 'active';
CREATE INDEX IF NOT EXISTS idx_licenses_territories_gin ON licenses USING GIN (territories);

CREATE TRIGGER trg_licenses_updated_at
  BEFORE UPDATE ON licenses
  FOR EACH ROW EXECUTE FUNCTION set_updated_at();

-- ============================================================================
-- 20. NOTIFICATIONS
-- ============================================================================
CREATE TABLE IF NOT EXISTS notifications (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES users (id) ON DELETE CASCADE,
  profile_id UUID REFERENCES profiles (id) ON DELETE CASCADE,
  category TEXT NOT NULL DEFAULT 'system'
    CHECK (category IN ('system', 'release', 'billing', 'security', 'creator', 'moderation', 'promo')),
  channel TEXT NOT NULL DEFAULT 'in_app'
    CHECK (channel IN ('in_app', 'push', 'email', 'sms')),
  title TEXT NOT NULL,
  body TEXT NOT NULL,
  action_url TEXT,
  payload JSONB NOT NULL DEFAULT '{}'::jsonb,
  is_read BOOLEAN NOT NULL DEFAULT FALSE,
  read_at TIMESTAMPTZ,
  sent_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_notifications_user_unread
  ON notifications (user_id, created_at DESC)
  WHERE is_read = FALSE;
CREATE INDEX IF NOT EXISTS idx_notifications_user_created ON notifications (user_id, created_at DESC);

-- ============================================================================
-- 21. REPORTS (Content & Stream Moderation Queue)
-- ============================================================================
CREATE TABLE IF NOT EXISTS reports (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  reporter_user_id UUID REFERENCES users (id) ON DELETE SET NULL,
  reporter_email TEXT,
  content_id UUID REFERENCES contents (id) ON DELETE SET NULL,
  external_content_ref TEXT,
  episode_id UUID REFERENCES episodes (id) ON DELETE SET NULL,
  channel_id UUID REFERENCES channels (id) ON DELETE SET NULL,
  reason TEXT NOT NULL
    CHECK (reason IN (
      'broken_stream',
      'copyright',
      'inappropriate_content',
      'audio_subtitle_sync',
      'wrong_metadata',
      'spam',
      'other'
    )),
  details TEXT,
  status TEXT NOT NULL DEFAULT 'pending'
    CHECK (status IN ('pending', 'in_review', 'resolved', 'dismissed')),
  priority TEXT NOT NULL DEFAULT 'normal'
    CHECK (priority IN ('low', 'normal', 'high', 'critical')),
  reviewed_by UUID REFERENCES users (id) ON DELETE SET NULL,
  resolution_note TEXT,
  resolved_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_reports_status_priority ON reports (status, priority, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_reports_content_id ON reports (content_id) WHERE content_id IS NOT NULL;
CREATE INDEX IF NOT EXISTS idx_reports_reporter_user ON reports (reporter_user_id) WHERE reporter_user_id IS NOT NULL;

CREATE TRIGGER trg_reports_updated_at
  BEFORE UPDATE ON reports
  FOR EACH ROW EXECUTE FUNCTION set_updated_at();

-- ============================================================================
-- 22. AUDIT_LOGS (Immutable Security & Admin Trail)
-- ============================================================================
CREATE TABLE IF NOT EXISTS audit_logs (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  actor_user_id UUID REFERENCES users (id) ON DELETE SET NULL,
  actor_email TEXT,
  actor_role TEXT,
  action TEXT NOT NULL,
  resource_type TEXT NOT NULL,
  resource_id TEXT,
  ip_address INET,
  user_agent TEXT,
  request_id TEXT,
  status_code SMALLINT,
  before_state JSONB,
  after_state JSONB,
  metadata JSONB NOT NULL DEFAULT '{}'::jsonb,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_audit_logs_created_at ON audit_logs (created_at DESC);
CREATE INDEX IF NOT EXISTS idx_audit_logs_actor ON audit_logs (actor_user_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_audit_logs_resource ON audit_logs (resource_type, resource_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_audit_logs_action ON audit_logs (action, created_at DESC);
