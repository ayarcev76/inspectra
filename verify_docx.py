from docx import Document

d = Document(r'C:/Users/Александр/Inspectra/dokladnaya_zapiska.docx')
lines = []
lines.append('Paragraphs: ' + str(len(d.paragraphs)))
lines.append('Tables: ' + str(len(d.tables)))
lines.append('')
lines.append('=== First 30 paragraphs ===')
for i, p in enumerate(d.paragraphs[:30]):
    text = p.text[:80] if p.text else '(empty)'
    lines.append(str(i) + ': ' + text)

lines.append('')
lines.append('=== All tables ===')
for tidx, table in enumerate(d.tables):
    lines.append('Table ' + str(tidx) + ': ' + str(len(table.rows)) + ' rows x ' + str(len(table.columns)) + ' cols')
    for ridx, row in enumerate(table.rows[:3]):
        cells = [cell.text[:30] for cell in row.cells]
        lines.append('  Row ' + str(ridx) + ': ' + ' | '.join(cells))

with open('C:/tmp/docx_verify.txt', 'w', encoding='utf-8') as f:
    f.write('\n'.join(lines))
print('Written')
