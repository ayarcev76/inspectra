-- Migration 004: Add inspection source and system settings

-- 1. Create inspection_source enum
CREATE TYPE inspectionsource AS ENUM ('web', 'mobile', 'api');

-- 2. Add source column to inspections
ALTER TABLE inspections ADD COLUMN IF NOT EXISTS source inspectionsource;

-- 3. Create system_settings table
CREATE TYPE setting_type_enum AS ENUM ('boolean', 'integer', 'string', 'json');

CREATE TABLE IF NOT EXISTS system_settings (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    key VARCHAR(128) NOT NULL UNIQUE,
    value JSONB NOT NULL DEFAULT '{}',
    setting_type setting_type_enum NOT NULL DEFAULT 'boolean',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- 4. Insert default settings
-- Значения хранятся как JSONB, setting_type — строчные enum значения
INSERT INTO system_settings (key, value, setting_type) VALUES
    ('web_inspection_creation',    true::jsonb, 'boolean'),
    ('auto_generate_acts',         true::jsonb, 'boolean'),
    ('mobile_sync_batch_size',     100::jsonb, 'integer'),
    ('mobile_sync_interval_minutes', 5::jsonb, 'integer'),
    ('mobile_sync_max_retries',    3::jsonb, 'integer'),
    ('data_quality_rating',        false::jsonb, 'boolean'),
    ('weekly_pptx_reports',        false::jsonb, 'boolean')
ON CONFLICT (key) DO NOTHING;

-- 5. Update alembic version
INSERT INTO alembic_version (version_num) VALUES ('004_add_inspection_source_settings')
ON CONFLICT (version_num) DO NOTHING;
