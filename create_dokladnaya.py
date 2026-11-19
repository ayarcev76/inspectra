from docx import Document
from docx.shared import Pt, Inches, Cm, RGBColor
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.enum.table import WD_TABLE_ALIGNMENT
from docx.oxml.ns import qn

doc = Document()

# Page setup: A4
section = doc.sections[0]
section.page_width = Cm(21)
section.page_height = Cm(29.7)
section.top_margin = Cm(2)
section.right_margin = Cm(1)
section.bottom_margin = Cm(2)
section.left_margin = Cm(1.8)

# Style setup
style = doc.styles['Normal']
font = style.font
font.name = 'Calibri'
font.size = Pt(12)

# Helper
def add_para(text, bold=False, italic=False, size=12, align=None, space_after=6, space_before=0, color=None):
    p = doc.add_paragraph()
    run = p.add_run(text)
    run.font.name = 'Calibri'
    run.font.size = Pt(size)
    run.font.bold = bold
    run.font.italic = italic
    if color:
        run.font.color.rgb = RGBColor(*color)
    run.font.east_asia = 'Calibri'
    if align:
        p.alignment = align
    p.paragraph_format.space_after = Pt(space_after)
    p.paragraph_format.space_before = Pt(space_before)
    return p

def add_heading2(text):
    p = doc.add_heading(text, level=2)
    for run in p.runs:
        run.font.name = 'Calibri'
        run.font.size = Pt(14)
    return p

# ─── Header ───
p = doc.add_paragraph()
p.alignment = WD_ALIGN_PARAGRAPH.RIGHT
run = p.add_run('Начальнику управления')
run.font.name = 'Calibri'
run.font.size = Pt(12)

p = doc.add_paragraph()
p.alignment = WD_ALIGN_PARAGRAPH.RIGHT
run = p.add_run('охраны труда')
run.font.name = 'Calibri'
run.font.size = Pt(12)
run.font.bold = True

add_para('', size=6, space_after=0)  # spacer

# ─── Title ───
add_para('ДОКЛАДНАЯ ЗАПИСКА', bold=True, size=14, align=WD_ALIGN_PARAGRAPH.CENTER, space_before=12, space_after=6)
add_para('О внедрении стандартизированной системы инспекций', bold=True, size=12, align=WD_ALIGN_PARAGRAPH.CENTER, space_after=2)
add_para('производственной безопасности', bold=True, size=12, align=WD_ALIGN_PARAGRAPH.CENTER, space_after=12)

# ─── Section 1 ───
add_para('1. Текущее состояние и выявленные проблемы', bold=True, size=14, space_after=6)
add_para('В ходе анализа практики проведения инспекций производственной безопасности выявлены следующие системные проблемы:', size=12, space_after=6)

problems = [
    'Субъективность оценок — разные инспекторы дают различные оценки одним и тем же условиям. Отсутствие единых критериев приводит к тому, что результат проверки зависит от личности проверяющего.',
    'Потеря данных и задержки — бумажные чек-листы подвержены риску утери, повреждения, ошибки при заполнении. Акты формируются вручную в течение нескольких дней.',
    'Отсутствие прозрачного планирования — руководство не видит реального объёма проведённых проверок, плановую загрузку инспекторов, динамику нарушений.',
    'Ручная отчётность — формирование еженедельных презентаций, актов, докладных записок занимает значительное время. Высокая вероятность ошибок.',
]

for prob in problems:
    p = doc.add_paragraph(style='List Bullet')
    run = p.add_run(prob)
    run.font.name = 'Calibri'
    run.font.size = Pt(12)

add_para('', size=6, space_after=0)

# ─── Section 2 ───
add_para('2. Предлагаемое решение: система Inspectra', bold=True, size=14, space_after=6)

add_para('Краткое описание: ', bold=True, size=12, space_after=2)
add_para('Автоматизированная система инспекций производственной безопасности, обеспечивающая стандартизированный подход к проверкам на всех предприятиях.', size=12, space_after=6)

add_para('Ключевая идея: ', bold=True, size=12, space_after=2)
add_para('Применение единых чек-листов из «Патруля безопасности» на всех предприятиях. Это обеспечивает измерение показателей производственной безопасности «одной линейкой» — независимо от того, на каком предприятии и кто проводит инспекцию, критерии оценки остаются неизменными.', size=12, space_after=12)

# ─── Section 3 ───
add_para('3. Структура чек-листов', bold=True, size=14, space_after=6)

checklists = [
    ('Ремонтные работы', 'Документы, персонал, СИЗ, рабочее место, оборудование'),
    ('Огневые работы', 'Документы, персонал, СИЗ, рабочее место, оборудование'),
    ('Работы на высоте', 'Документы, персонал, СИЗ, средства защиты, леса'),
    ('Газоопасные работы', 'Документы, персонал, СИЗ, газоанализ, ёмкости'),
    ('Подъёмные сооружения', 'Документы, персонал, СИЗ, строповка, технические нормы'),
    ('Электроустановки', 'Документы, персонал, СИЗ, оборудование, заземление'),
    ('Оценка рабочего места', 'Организация, освещение, инструмент, СИЗ'),
]

add_para('Система включает 7 типов чек-листов (всего 234 пункта):', size=12, space_after=6)

# Table
table = doc.add_table(rows=1, cols=3)
table.alignment = WD_TABLE_ALIGNMENT.CENTER
table.autofit = True

# Header row
hdr = table.rows[0]
cells = [hdr.cells[0], hdr.cells[1], hdr.cells[2]]
headers = ['Вид работ', 'Пунктов', 'Области проверки']
widths_pct = [40, 15, 45]

for i, (cell, text, wp) in enumerate(zip(cells, headers, widths_pct)):
    cell.width = Inches(wp / 100 * 6)
    p = cell.paragraphs[0]
    run = p.add_run(text)
    run.font.name = 'Calibri'
    run.font.size = Pt(11)
    run.font.bold = True
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER if i == 1 else WD_ALIGN_PARAGRAPH.LEFT

# Fill rows
counts = [30, 42, 28, 33, 29, 41, 31]
total = sum(counts)

for idx, ((name, desc), count) in enumerate(zip(checklists, counts)):
    row = table.add_row()
    row.cells[0].paragraphs[0].clear()
    run = row.cells[0].paragraphs[0].add_run(name)
    run.font.name = 'Calibri'
    run.font.size = Pt(11)

    row.cells[1].paragraphs[0].clear()
    p = row.cells[1].paragraphs[0]
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    run = p.add_run(str(count))
    run.font.name = 'Calibri'
    run.font.size = Pt(11)

    row.cells[2].paragraphs[0].clear()
    run = row.cells[2].paragraphs[0].add_run(desc)
    run.font.name = 'Calibri'
    run.font.size = Pt(10)

# Total row
row = table.add_row()
row.cells[0].paragraphs[0].clear()
run = row.cells[0].paragraphs[0].add_run('ИТОГО')
run.font.name = 'Calibri'
run.font.size = Pt(11)
run.font.bold = True

row.cells[1].paragraphs[0].clear()
p = row.cells[1].paragraphs[0]
p.alignment = WD_ALIGN_PARAGRAPH.CENTER
run = p.add_run(str(total))
run.font.name = 'Calibri'
run.font.size = Pt(11)
run.font.bold = True

row.cells[2].paragraphs[0].clear()

add_para('', size=12, space_after=0)

# ─── Section 4 ───
add_para('4. Ключевые преимущества', bold=True, size=14, space_after=6)

add_heading2('4.1. Единые стандарты на всех предприятиях')
add_para('Чек-листы из «Патруля безопасности» применяются на всех предприятиях. Это гарантирует:', size=12, space_after=4)

benefits = [
    'Одинаковые критерии оценки на всех площадках, независимо от специфики предприятия',
    'Сравнимость данных: результаты проверок разных предприятий можно объективно сопоставлять',
    'Снижение влияния человеческого фактора: результат зависит от состояния, а не от личности инспектора',
    'Возможность ротации инспекторов между предприятиями без потери качества',
]
for b in benefits:
    p = doc.add_paragraph(style='List Bullet')
    run = p.add_run(b)
    run.font.name = 'Calibri'
    run.font.size = Pt(12)

add_heading2('4.2. Объективность и стандарт качества')
add_para('Каждый пункт чек-листа содержит:', size=12, space_after=4)

items = [
    'Чёткую формулировку проверяемого условия',
    'Ссылку на нормативный документ (ГОСТ, СП, ФЗ, ПБ)',
    'Категорию нарушения и возможные санкции (штрафы, предписания)',
]
for item in items:
    p = doc.add_paragraph(style='List Bullet')
    run = p.add_run(item)
    run.font.name = 'Calibri'
    run.font.size = Pt(12)

add_heading2('4.3. Автоматизация отчётности')
add_para('При выявлении нарушений система автоматически формирует:', size=12, space_after=6)

reports = [
    ('Акт проверки', 'Сразу после завершения', 'Нарушения + цитаты нормативов + фото'),
    ('Еженедельная презентация', 'Каждый четверг (за прошлую неделю)', 'Диаграммы, статистика, критические нарушения'),
    ('Докладная записка', 'При наличии критических нарушений', 'Резюме, ТОП нарушений, рекомендации'),
    ('Ежемесячный отчёт', '1-го числа за предыдущий месяц', 'Сводка по предприятиям, инспекторам, план/факт'),
]

report_table = doc.add_table(rows=1, cols=3)
report_table.autofit = True
rp_hdr = report_table.rows[0]
report_headers = ['Документ', 'Когда формируется', 'Содержание']
for i, (cell, text) in enumerate(zip(rp_hdr.cells, report_headers)):
    p = cell.paragraphs[0]
    run = p.add_run(text)
    run.font.name = 'Calibri'
    run.font.size = Pt(11)
    run.font.bold = True
    if i == 1:
        p.alignment = WD_ALIGN_PARAGRAPH.CENTER

for name, when, content in reports:
    row = report_table.add_row()
    row.cells[0].paragraphs[0].clear()
    run = row.cells[0].paragraphs[0].add_run(name)
    run.font.name = 'Calibri'
    run.font.size = Pt(11)
    run.font.bold = True

    row.cells[1].paragraphs[0].clear()
    p = row.cells[1].paragraphs[0]
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    run = p.add_run(when)
    run.font.name = 'Calibri'
    run.font.size = Pt(10)

    row.cells[2].paragraphs[0].clear()
    run = row.cells[2].paragraphs[0].add_run(content)
    run.font.name = 'Calibri'
    run.font.size = Pt(10)

add_para('', size=12, space_after=0)

# ─── Section 5 ───
add_para('5. Ожидаемый экономический эффект', bold=True, size=14, space_after=6)

effect_table = doc.add_table(rows=1, cols=2)
effect_table.autofit = True
ehdr = effect_table.rows[0]

ehdr.cells[0].paragraphs[0].clear()
run = ehdr.cells[0].paragraphs[0].add_run('Показатель')
run.font.name = 'Calibri'
run.font.size = Pt(11)
run.font.bold = True

ehdr.cells[1].paragraphs[0].clear()
p = ehdr.cells[1].paragraphs[0]
p.alignment = WD_ALIGN_PARAGRAPH.CENTER
run = p.add_run('До / После внедрения')
run.font.name = 'Calibri'
run.font.size = Pt(11)
run.font.bold = True

effects = [
    ('Время на формирование акта', 'До: 2–3 часа  |  После: 5 секунд'),
    ('Время на еженедельную презентацию', 'До: 1 рабочий день  |  После: автоматически'),
    ('Потеря данных', 'До: регулярная утрата  |  После: 100% защита'),
    ('Объективность оценок', 'До: зависит от инспектора  |  После: единая линейка'),
]

for name, before_after in effects:
    row = effect_table.add_row()
    row.cells[0].paragraphs[0].clear()
    run = row.cells[0].paragraphs[0].add_run(name)
    run.font.name = 'Calibri'
    run.font.size = Pt(11)
    run.font.bold = True

    row.cells[1].paragraphs[0].clear()
    run = row.cells[1].paragraphs[0].add_run(before_after)
    run.font.name = 'Calibri'
    run.font.size = Pt(11)

add_para('', size=12, space_after=0)

# ─── Section 6 ───
add_para('6. Порядок внедрения', bold=True, size=14, space_after=6)
add_para('Ожидаемый срок: 10 недель.', bold=True, size=12, space_after=6)

stages = [
    ('Недели 1–2', 'Фундамент', 'Предприятия, роли, чек-листы'),
    ('Недели 3–4', 'Планирование', 'Распределение по подразделениям'),
    ('Недели 5–6', 'Мобильное', 'Офлайн-чек-листы, камера, синхронизация'),
    ('Недели 7–8', 'Отчётность', 'Акты, презентации, PDF'),
    ('Недели 9–10', 'Завершение', 'Тестирование, деплой'),
]

for num, title, desc in stages:
    p = doc.add_paragraph()
    r1 = p.add_run(num + '. ' + title + ': ')
    r1.font.name = 'Calibri'
    r1.font.size = Pt(12)
    r1.font.bold = True
    r2 = p.add_run(desc)
    r2.font.name = 'Calibri'
    r2.font.size = Pt(12)
    p.paragraph_format.space_after = Pt(4)

add_para('', size=12, space_after=0)

# ─── Section 7 ───
add_para('7. Заключение', bold=True, size=14, space_after=6)
add_para('Внедрение системы Inspectra позволит:', size=12, space_after=6)

conclusions = [
    'Повысить объективность и единообразие оценок безопасности на всех предприятиях',
    'Сократить время на формирование отчётной документации более чем на 85%',
    'Обеспечить прозрачный контроль выполнения планов инспекций',
    'Снизить риски штрафов за счёт нормативного обоснования нарушений',
    'Обеспечить непрерывность работы без интернета на площадке',
]
for c in conclusions:
    p = doc.add_paragraph(style='List Bullet')
    run = p.add_run(c)
    run.font.name = 'Calibri'
    run.font.size = Pt(12)

add_para('', size=6, space_after=0)
add_para('Прошу рассмотреть данное предложение и дать поручение на внедрение системы Inspectra.', bold=True, size=12, space_after=24)

# Signature
p = doc.add_paragraph()
run = p.add_run('Дата: ________________')
run.font.name = 'Calibri'
run.font.size = Pt(12)
p2 = doc.add_paragraph()
p2.alignment = WD_ALIGN_PARAGRAPH.RIGHT
run2 = p2.add_run('Подпись / Ф.И.О.')
run2.font.name = 'Calibri'
run2.font.size = Pt(12)
run2.font.bold = True

# Save
path = r'C:\Users\Александр\Inspectra\dokladnaya_zapiska.docx'
doc.save(path)
print('DOCX saved: ' + path)
