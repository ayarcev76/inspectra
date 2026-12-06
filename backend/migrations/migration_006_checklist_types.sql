-- Migration: Add checklist_types table (006)
-- Adds a table for editable checklist types (replaces hardcoded enum)

-- 1. Create checklist_types table
CREATE TABLE IF NOT EXISTS checklist_types (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    code VARCHAR(50) NOT NULL UNIQUE,
    name VARCHAR(100) NOT NULL,
    description TEXT,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    order_index INTEGER NOT NULL DEFAULT 0,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 2. Create index on code for uniqueness check
CREATE INDEX IF NOT EXISTS idx_checklist_types_code ON checklist_types(code);

-- 3. Seed data: 8 checklist types from hardcoded constants
INSERT INTO checklist_types (code, name, description, is_active, order_index) VALUES
    ('repair', 'Ремонтные работы', 'Чек-лист для ремонтных работ на промышленном оборудовании', TRUE, 1),
    ('hot_work', 'Горячие работы', 'Чек-лист для горячих работ (сварка, резка и др.)', TRUE, 2),
    ('work_at_height', 'Работы на высоте', 'Чек-лист для работ на высоте более 1.8 метров', TRUE, 3),
    ('gas_dangerous', 'Газоопасные работы', 'Чек-лист для газоопасных работ', TRUE, 4),
    ('earth_work', 'Земляные работы', 'Чек-лист для земляных работ и котлованов', TRUE, 5),
    ('lifting', 'Стропальные работы', 'Чек-лист для стропальных и подъёмных работ', TRUE, 6),
    ('electrical', 'Электромонтажные работы', 'Чек-лист для электромонтажных работ', TRUE, 7),
    ('workspace', 'Рабочее место', 'Чек-лист для проверки организации рабочего места', TRUE, 8)
ON CONFLICT (code) DO NOTHING;
