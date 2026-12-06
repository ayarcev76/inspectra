-- Migration 003: Add global_safety_rules and update checklist_item_flags

-- 1. Create global_safety_rules table
CREATE TABLE IF NOT EXISTS global_safety_rules (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name VARCHAR(255) NOT NULL,
    code VARCHAR(100) NOT NULL UNIQUE,
    description TEXT,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    order_index INTEGER NOT NULL DEFAULT 0,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- 2. Add new columns to checklist_item_flags
ALTER TABLE checklist_item_flags 
    ADD COLUMN IF NOT EXISTS safety_rule_id UUID REFERENCES global_safety_rules(id),
    ADD COLUMN IF NOT EXISTS photo_required_yes BOOLEAN NOT NULL DEFAULT FALSE,
    ADD COLUMN IF NOT EXISTS photo_required_no BOOLEAN NOT NULL DEFAULT FALSE,
    ADD COLUMN IF NOT EXISTS allow_na BOOLEAN NOT NULL DEFAULT FALSE;

-- 3. Drop old columns
ALTER TABLE checklist_item_flags 
    DROP COLUMN IF EXISTS safety_rule,
    DROP COLUMN IF EXISTS photo_required;

-- 4. Update alembic version
INSERT INTO alembic_version (version_num) VALUES ('003_safety_rules_flags')
ON CONFLICT (version_num) DO NOTHING;
