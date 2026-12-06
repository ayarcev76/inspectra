-- Migration: Add organizations hierarchy (005)
-- Adds organization level to the enterprise hierarchy

-- 1. Create user_scope_level enum
DO $$ BEGIN
    CREATE TYPE user_scope_level AS ENUM ('admin', 'organization', 'enterprise', 'department');
EXCEPTION
    WHEN duplicate_object THEN null;
END $$;

-- 2. Create organizations table
CREATE TABLE IF NOT EXISTS organizations (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name VARCHAR(255) NOT NULL,
    address TEXT,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 3. Add organization_id and scope_level to user_roles
ALTER TABLE user_roles ADD COLUMN organization_id UUID REFERENCES organizations(id);
ALTER TABLE user_roles ADD COLUMN scope_level user_scope_level NOT NULL DEFAULT 'admin';

-- 4. Add organization_id to enterprises
ALTER TABLE enterprises ADD COLUMN organization_id UUID REFERENCES organizations(id);

-- 5. Add organization_id to inspections
ALTER TABLE inspections ADD COLUMN organization_id UUID;

-- 6. Add organization_id to checklists
ALTER TABLE checklists ADD COLUMN organization_id UUID;

-- 7. Create index on organizations.name for uniqueness check
CREATE INDEX idx_organizations_name ON organizations(name);

-- 8. Create index on enterprises.organization_id
CREATE INDEX idx_enterprises_organization_id ON enterprises(organization_id);

-- 9. Create index on inspections.organization_id
CREATE INDEX idx_inspections_organization_id ON inspections(organization_id);

-- 10. Create index on user_roles.organization_id
CREATE INDEX idx_user_roles_organization_id ON user_roles(organization_id);
