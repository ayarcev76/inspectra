-- Add inspection_no column to inspections table
ALTER TABLE inspections ADD COLUMN inspection_no VARCHAR(20);

-- Generate numbers for existing records
WITH numbered AS (
    SELECT id, ROW_NUMBER() OVER (ORDER BY created_at) as rn
    FROM inspections
)
UPDATE inspections
SET inspection_no = 'INS-' || EXTRACT(YEAR FROM created_at)::TEXT || '-' ||
    LPAD(rn::TEXT, 4, '0')
FROM numbered
WHERE inspections.id = numbered.id;

-- Make non-null after populating
ALTER TABLE inspections ALTER COLUMN inspection_no SET NOT NULL;
ALTER TABLE inspections ADD CONSTRAINT uq_inspections_inspection_no UNIQUE (inspection_no);
