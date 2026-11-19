const {
  Document, Packer, Paragraph, TextRun, Table, TableRow, TableCell,
  AlignmentType, BorderStyle, WidthType, ShadingType,
  LevelFormat, HeadingLevel, TabStopType, TabStopPosition
} = require('docx');

const fs = require('fs');

// A4 dimensions in DXA
const PAGE_W = 11906;
const PAGE_H = 16838;
const M_TOP = 1440;
const M_RIGHT = 1000;
const M_BOTTOM = 1440;
const M_LEFT = 1800;

const border = { style: BorderStyle.SINGLE, size: 1, color: "888888" };
const tBorders = { top: border, bottom: border, left: border, right: border };

const checklists = [
  { name: "Ремонтные работы", items: 30 },
  { name: "Огневые работы", items: 42 },
  { name: "Работы на высоте", items: 28 },
  { name: "Газоопасные работы", items: 33 },
  { name: "Подъёмные сооружения", items: 29 },
  { name: "Электроустановки", items: 41 },
  { name: "Оценка рабочего места", items: 31 },
];
const totalItems = checklists.reduce((s, c) => s + c.items, 0);

const font = "Calibri";
const runProps = (text, opts) => new TextRun({
  text,
  font,
  size: opts.size || 24,
  bold: !!opts.bold,
  italics: !!opts.italics,
  color: opts.color || "000000",
  eastAsia: opts.eastAsia || font,
});

const doc = new Document({
  styles: {
    default: {
      document: { run: { font: font, size: 24 } },
    },
    paragraphStyles: [
      {
        id: "Heading1",
        name: "Heading 1",
        basedOn: "Normal",
        next: "Normal",
        quickFormat: true,
        run: { size: 30, bold: true, font: font },
        paragraph: { spacing: { before: 200, after: 160 }, outlineLevel: 0 },
      },
    ],
  },
  sections: [{
    properties: {
      page: {
        width: PAGE_W,
        height: PAGE_H,
        margin: {
          top: M_TOP,
          right: M_RIGHT,
          bottom: M_BOTTOM,
          left: M_LEFT,
        },
      },
    },
    children: [
      // --- Header: кому ---
      new Paragraph({
        children: [runProps("Начальнику управления", { size: 22 })],
        alignment: AlignmentType.RIGHT,
      }),
      new Paragraph({
        children: [runProps("охраны труда", { size: 22, bold: true })],
        alignment: AlignmentType.RIGHT,
      }),

      // --- Заголовок ---
      new Paragraph({
        children: [runProps("ДОКЛАДНАЯ ЗАПИСКА", { size: 28, bold: true })],
        alignment: AlignmentType.CENTER,
        spacing: { before: 240, after: 200 },
      }),

      new Paragraph({
        children: [runProps("О внедрении стандартизированной системы инспекций", { size: 24, bold: true })],
        alignment: AlignmentType.CENTER,
      }),
      new Paragraph({
        children: [runProps("производственной безопасности", { size: 24, bold: true })],
        alignment: AlignmentType.CENTER,
        spacing: { after: 400 },
      }),

      // --- Раздел 1 ---
      new Paragraph({
        children: [runProps("1. Текущее состояние и выявленные проблемы", { size: 26, bold: true })],
        heading: HeadingLevel.HEADING_1,
        spacing: { after: 160 },
      }),

      new Paragraph({
        children: [runProps("В ходе анализа практики проведения инспекций производственной безопасности выявлены следующие системные проблемы:", { size: 22 })],
        spacing: { after: 160 },
      }),

      // Bullet 1
      new Paragraph({
        numbering: { reference: "bullets", level: 0 },
        children: [runProps("Субъективность оценок — разные инспекторы дают различные оценки одним и тем же условиям. Отсутствие единых критериев приводит к тому, что результат проверки зависит от личности проверяющего, а не от реального состояния безопасности.", { size: 22 })],
        spacing: { after: 100 },
      }),

      // Bullet 2
      new Paragraph({
        numbering: { reference: "bullets", level: 0 },
        children: [runProps("Потеря данных и задержки — бумажные чек-листы подвержены риску утери, повреждения, ошибки при заполнении. Акты формируются вручную в течение нескольких дней после инспекции.", { size: 22 })],
        spacing: { after: 100 },
      }),

      // Bullet 3
      new Paragraph({
        numbering: { reference: "bullets", level: 0 },
        children: [runProps("Отсутствие прозрачного планирования — руководство не видит реального объёма проведённых проверок, плановую загрузку инспекторов, динамику нарушений по подразделениям и предприятиям.", { size: 22 })],
        spacing: { after: 100 },
      }),

      // Bullet 4
      new Paragraph({
        numbering: { reference: "bullets", level: 0 },
        children: [runProps("Ручная отчётность — формирование еженедельных презентаций, актов, докладных записок занимает значительное время. Высокая вероятность ошибок.", { size: 22 })],
        spacing: { after: 300 },
      }),

      // --- Раздел 2 ---
      new Paragraph({
        children: [runProps("2. Предлагаемое решение: система Inspectra", { size: 26, bold: true })],
        heading: HeadingLevel.HEADING_1,
        spacing: { after: 160 },
      }),

      new Paragraph({
        children: [
          runProps("Краткое описание: ", { size: 22, bold: true }),
          runProps("Автоматизированная система инспекций производственной безопасности, обеспечивающая стандартизированный подход к проверкам на всех предприятиях.", { size: 22 }),
        ],
        spacing: { after: 160 },
      }),

      new Paragraph({
        children: [
          runProps("Ключевая идея: ", { size: 22, bold: true }),
          runProps("Применение единых чек-листов из «Патруля безопасности» на всех предприятиях. Это обеспечивает измерение показателей производственной безопасности «одной линейкой» — независимо от того, на каком предприятии и кто проводит инспекцию, критерии оценки остаются неизменными.", { size: 22 }),
        ],
        spacing: { after: 300 },
      }),

      // --- Раздел 3 ---
      new Paragraph({
        children: [runProps("3. Структура чек-листов", { size: 26, bold: true })],
        heading: HeadingLevel.HEADING_1,
        spacing: { after: 160 },
      }),

      new Paragraph({
        children: [
          runProps("Система включает 8 типов чек-листов (всего ", { size: 22 }),
          runProps(String(totalItems), { size: 22, bold: true }),
          runProps(" пунктов):", { size: 22 }),
        ],
        spacing: { after: 160 },
      }),

      // Table: чек-листы
      new Table({
        width: { size: 9600, type: WidthType.DXA },
        columnWidths: [3200, 1600, 4800],
        rows: [
          // Header
          new TableRow({
            children: [
              new TableCell({
                width: { size: 3200, type: WidthType.DXA },
                borders: tBorders,
                shading: { fill: "D5E8F0", type: ShadingType.CLEAR },
                margins: { top: 50, bottom: 50, left: 80, right: 80 },
                children: [new Paragraph({ children: [runProps("Вид работ", { size: 20, bold: true })] })],
              }),
              new TableCell({
                width: { size: 1600, type: WidthType.DXA },
                borders: tBorders,
                shading: { fill: "D5E8F0", type: ShadingType.CLEAR },
                margins: { top: 50, bottom: 50, left: 80, right: 80 },
                children: [new Paragraph({ children: [runProps("Пунктов", { size: 20, bold: true, align: AlignmentType.CENTER })] })],
              }),
              new TableCell({
                width: { size: 4800, type: WidthType.DXA },
                borders: tBorders,
                shading: { fill: "D5E8F0", type: ShadingType.CLEAR },
                margins: { top: 50, bottom: 50, left: 80, right: 80 },
                children: [new Paragraph({ children: [runProps("Области проверки", { size: 20, bold: true })] })],
              }),
            ],
          }),
          // Data rows
          ...checklists.map((cl) =>
            new TableRow({
              children: [
                new TableCell({
                  width: { size: 3200, type: WidthType.DXA },
                  borders: tBorders,
                  margins: { top: 50, bottom: 50, left: 80, right: 80 },
                  children: [new Paragraph({ children: [runProps(cl.name, { size: 20 })] })],
                }),
                new TableCell({
                  width: { size: 1600, type: WidthType.DXA },
                  borders: tBorders,
                  margins: { top: 50, bottom: 50, left: 80, right: 80 },
                  children: [new Paragraph({ children: [runProps(String(cl.items), { size: 20, align: AlignmentType.CENTER })] })],
                }),
                new TableCell({
                  width: { size: 4800, type: WidthType.DXA },
                  borders: tBorders,
                  margins: { top: 50, bottom: 50, left: 80, right: 80 },
                  children: [new Paragraph({ children: [runProps("Документы, персонал, СИЗ, рабочее место, оборудование, нормативная привязка", { size: 18 })] })],
                }),
              ],
            })
          ),
          // Total row
          new TableRow({
            children: [
              new TableCell({
                width: { size: 3200, type: WidthType.DXA },
                borders: tBorders,
                shading: { fill: "E8E8E8", type: ShadingType.CLEAR },
                margins: { top: 50, bottom: 50, left: 80, right: 80 },
                children: [new Paragraph({ children: [runProps("ИТОГО", { size: 20, bold: true })] })],
              }),
              new TableCell({
                width: { size: 1600, type: WidthType.DXA },
                borders: tBorders,
                shading: { fill: "E8E8E8", type: ShadingType.CLEAR },
                margins: { top: 50, bottom: 50, left: 80, right: 80 },
                children: [new Paragraph({ children: [runProps(String(totalItems), { size: 20, bold: true, align: AlignmentType.CENTER })] })],
              }),
              new TableCell({
                width: { size: 4800, type: WidthType.DXA },
                borders: tBorders,
                shading: { fill: "E8E8E8", type: ShadingType.CLEAR },
                margins: { top: 50, bottom: 50, left: 80, right: 80 },
                children: [],
              }),
            ],
          }),
        ],
      }),

      new Paragraph({ spacing: { after: 300 } }),

      // --- Раздел 4 ---
      new Paragraph({
        children: [runProps("4. Ключевые преимущества", { size: 26, bold: true })],
        heading: HeadingLevel.HEADING_1,
        spacing: { after: 160 },
      }),

      // 4.1
      new Paragraph({
        children: [runProps("4.1. Единые стандарты на всех предприятиях", { size: 24, bold: true })],
        heading: HeadingLevel.HEADING_2,
        spacing: { after: 120 },
      }),

      new Paragraph({
        children: [runProps("Чек-листы из «Патруля безопасности» применяются на всех предприятиях. Это гарантирует:", { size: 22 })],
        spacing: { after: 120 },
      }),

      new Paragraph({
        numbering: { reference: "bullets", level: 0 },
        children: [runProps("Одинаковые критерии оценки на всех площадках, независимо от специфики предприятия", { size: 22 })],
        spacing: { after: 80 },
      }),
      new Paragraph({
        numbering: { reference: "bullets", level: 0 },
        children: [runProps("Сравнимость данных: результаты проверок разных предприятий можно объективно сопоставлять", { size: 22 })],
        spacing: { after: 80 },
      }),
      new Paragraph({
        numbering: { reference: "bullets", level: 0 },
        children: [runProps("Снижение влияния человеческого фактора: результат проверки определяется фактическим состоянием, а не личностью инспектора", { size: 22 })],
        spacing: { after: 80 },
      }),
      new Paragraph({
        numbering: { reference: "bullets", level: 0 },
        children: [runProps("Возможность ротации инспекторов между предприятиями без потери качества", { size: 22 })],
        spacing: { after: 200 },
      }),

      // 4.2
      new Paragraph({
        children: [runProps("4.2. Объективность и стандарт качества", { size: 24, bold: true })],
        heading: HeadingLevel.HEADING_2,
        spacing: { before: 200, after: 120 },
      }),

      new Paragraph({
        children: [runProps("Каждый пункт чек-листа содержит:", { size: 22 })],
        spacing: { after: 120 },
      }),

      new Paragraph({
        numbering: { reference: "bullets", level: 0 },
        children: [runProps("Чёткую формулировку проверяемого условия", { size: 22 })],
        spacing: { after: 80 },
      }),
      new Paragraph({
        numbering: { reference: "bullets", level: 0 },
        children: [runProps("Ссылку на нормативный документ (ГОСТ, СП, ФЗ, ПБ)", { size: 22 })],
        spacing: { after: 80 },
      }),
      new Paragraph({
        numbering: { reference: "bullets", level: 0 },
        children: [runProps("Категорию нарушения и возможные санкции (штрафы, предписания)", { size: 22 })],
        spacing: { after: 200 },
      }),

      // 4.3
      new Paragraph({
        children: [runProps("4.3. Автоматизация отчётности", { size: 24, bold: true })],
        heading: HeadingLevel.HEADING_2,
        spacing: { before: 200, after: 120 },
      }),

      new Paragraph({
        children: [runProps("При выявлении нарушений система автоматически формирует:", { size: 22 })],
        spacing: { after: 120 },
      }),

      // Table: отчёты
      new Table({
        width: { size: 9600, type: WidthType.DXA },
        columnWidths: [2600, 3000, 4000],
        rows: [
          new TableRow({
            children: [
              new TableCell({
                width: { size: 2600, type: WidthType.DXA },
                borders: tBorders,
                shading: { fill: "D5E8F0", type: ShadingType.CLEAR },
                margins: { top: 50, bottom: 50, left: 80, right: 80 },
                children: [new Paragraph({ children: [runProps("Документ", { size: 20, bold: true })] })],
              }),
              new TableCell({
                width: { size: 3000, type: WidthType.DXA },
                borders: tBorders,
                shading: { fill: "D5E8F0", type: ShadingType.CLEAR },
                margins: { top: 50, bottom: 50, left: 80, right: 80 },
                children: [new Paragraph({ children: [runProps("Когда формируется", { size: 20, bold: true, align: AlignmentType.CENTER })] })],
              }),
              new TableCell({
                width: { size: 4000, type: WidthType.DXA },
                borders: tBorders,
                shading: { fill: "D5E8F0", type: ShadingType.CLEAR },
                margins: { top: 50, bottom: 50, left: 80, right: 80 },
                children: [new Paragraph({ children: [runProps("Содержание", { size: 20, bold: true })] })],
              }),
            ],
          }),
          new TableRow({
            children: [
              new TableCell({
                width: { size: 2600, type: WidthType.DXA },
                borders: tBorders,
                margins: { top: 50, bottom: 50, left: 80, right: 80 },
                children: [new Paragraph({ children: [runProps("Акт проверки", { size: 20, bold: true })] })],
              }),
              new TableCell({
                width: { size: 3000, type: WidthType.DXA },
                borders: tBorders,
                margins: { top: 50, bottom: 50, left: 80, right: 80 },
                children: [new Paragraph({ children: [runProps("Сразу после завершения инспекции", { size: 18, align: AlignmentType.CENTER })] })],
              }),
              new TableCell({
                width: { size: 4000, type: WidthType.DXA },
                borders: tBorders,
                margins: { top: 50, bottom: 50, left: 80, right: 80 },
                children: [new Paragraph({ children: [runProps("Нарушения + цитаты нормативов + фото", { size: 18 })] })],
              }),
            ],
          }),
          new TableRow({
            children: [
              new TableCell({
                width: { size: 2600, type: WidthType.DXA },
                borders: tBorders,
                margins: { top: 50, bottom: 50, left: 80, right: 80 },
                children: [new Paragraph({ children: [runProps("Еженедельная презентация", { size: 20, bold: true })] })],
              }),
              new TableCell({
                width: { size: 3000, type: WidthType.DXA },
                borders: tBorders,
                margins: { top: 50, bottom: 50, left: 80, right: 80 },
                children: [new Paragraph({ children: [runProps("Каждый четверг (за прошлую неделю)", { size: 18, align: AlignmentType.CENTER })] })],
              }),
              new TableCell({
                width: { size: 4000, type: WidthType.DXA },
                borders: tBorders,
                margins: { top: 50, bottom: 50, left: 80, right: 80 },
                children: [new Paragraph({ children: [runProps("Диаграммы, статистика, критические нарушения", { size: 18 })] })],
              }),
            ],
          }),
          new TableRow({
            children: [
              new TableCell({
                width: { size: 2600, type: WidthType.DXA },
                borders: tBorders,
                margins: { top: 50, bottom: 50, left: 80, right: 80 },
                children: [new Paragraph({ children: [runProps("Докладная записка", { size: 20, bold: true })] })],
              }),
              new TableCell({
                width: { size: 3000, type: WidthType.DXA },
                borders: tBorders,
                margins: { top: 50, bottom: 50, left: 80, right: 80 },
                children: [new Paragraph({ children: [runProps("При наличии критических нарушений", { size: 18, align: AlignmentType.CENTER })] })],
              }),
              new TableCell({
                width: { size: 4000, type: WidthType.DXA },
                borders: tBorders,
                margins: { top: 50, bottom: 50, left: 80, right: 80 },
                children: [new Paragraph({ children: [runProps("Резюме, ТОП нарушений, рекомендации", { size: 18 })] })],
              }),
            ],
          }),
          new TableRow({
            children: [
              new TableCell({
                width: { size: 2600, type: WidthType.DXA },
                borders: tBorders,
                margins: { top: 50, bottom: 50, left: 80, right: 80 },
                children: [new Paragraph({ children: [runProps("Ежемесячный отчёт", { size: 20, bold: true })] })],
              }),
              new TableCell({
                width: { size: 3000, type: WidthType.DXA },
                borders: tBorders,
                margins: { top: 50, bottom: 50, left: 80, right: 80 },
                children: [new Paragraph({ children: [runProps("1-го числа за предыдущий месяц", { size: 18, align: AlignmentType.CENTER })] })],
              }),
              new TableCell({
                width: { size: 4000, type: WidthType.DXA },
                borders: tBorders,
                margins: { top: 50, bottom: 50, left: 80, right: 80 },
                children: [new Paragraph({ children: [runProps("Сводка по предприятиям, инспекторам, план/факт", { size: 18 })] })],
              }),
            ],
          }),
        ],
      }),

      new Paragraph({ spacing: { before: 300, after: 300 } }),

      // --- Раздел 5 ---
      new Paragraph({
        children: [runProps("5. Ожидаемый экономический эффект", { size: 26, bold: true })],
        heading: HeadingLevel.HEADING_1,
        spacing: { after: 160 },
      }),

      // Table: эффект
      new Table({
        width: { size: 9600, type: WidthType.DXA },
        columnWidths: [2800, 6800],
        rows: [
          new TableRow({
            children: [
              new TableCell({
                width: { size: 2800, type: WidthType.DXA },
                borders: tBorders,
                shading: { fill: "D5E8F0", type: ShadingType.CLEAR },
                margins: { top: 50, bottom: 50, left: 80, right: 80 },
                children: [new Paragraph({ children: [runProps("Показатель", { size: 20, bold: true })] })],
              }),
              new TableCell({
                width: { size: 6800, type: WidthType.DXA },
                borders: tBorders,
                shading: { fill: "D5E8F0", type: ShadingType.CLEAR },
                margins: { top: 50, bottom: 50, left: 80, right: 80 },
                children: [new Paragraph({ children: [runProps("До / После внедрения", { size: 20, bold: true, align: AlignmentType.CENTER })] })],
              }),
            ],
          }),
          new TableRow({
            children: [
              new TableCell({
                width: { size: 2800, type: WidthType.DXA },
                borders: tBorders,
                margins: { top: 50, bottom: 50, left: 80, right: 80 },
                children: [new Paragraph({ children: [runProps("Время на формирование акта", { size: 20, bold: true })] })],
              }),
              new TableCell({
                width: { size: 6800, type: WidthType.DXA },
                borders: tBorders,
                margins: { top: 50, bottom: 50, left: 80, right: 80 },
                children: [
                  new Paragraph({ children: [runProps("До: 2–3 часа", { size: 20 })] }),
                  new Paragraph({ children: [runProps("После: 5 секунд (автоматически)", { size: 20, color: "008000", bold: true })] }),
                ],
              }),
            ],
          }),
          new TableRow({
            children: [
              new TableCell({
                width: { size: 2800, type: WidthType.DXA },
                borders: tBorders,
                margins: { top: 50, bottom: 50, left: 80, right: 80 },
                children: [new Paragraph({ children: [runProps("Время на еженедельную презентацию", { size: 20, bold: true })] })],
              }),
              new TableCell({
                width: { size: 6800, type: WidthType.DXA },
                borders: tBorders,
                margins: { top: 50, bottom: 50, left: 80, right: 80 },
                children: [
                  new Paragraph({ children: [runProps("До: 1 рабочий день", { size: 20 })] }),
                  new Paragraph({ children: [runProps("После: автоматически каждый четверг", { size: 20, color: "008000", bold: true })] }),
                ],
              }),
            ],
          }),
          new TableRow({
            children: [
              new TableCell({
                width: { size: 2800, type: WidthType.DXA },
                borders: tBorders,
                margins: { top: 50, bottom: 50, left: 80, right: 80 },
                children: [new Paragraph({ children: [runProps("Потеря данных", { size: 20, bold: true })] })],
              }),
              new TableCell({
                width: { size: 6800, type: WidthType.DXA },
                borders: tBorders,
                margins: { top: 50, bottom: 50, left: 80, right: 80 },
                children: [
                  new Paragraph({ children: [runProps("До: регулярная утрата бумажных носителей", { size: 20 })] }),
                  new Paragraph({ children: [runProps("После: 100% защита в облаке", { size: 20, color: "008000", bold: true })] }),
                ],
              }),
            ],
          }),
          new TableRow({
            children: [
              new TableCell({
                width: { size: 2800, type: WidthType.DXA },
                borders: tBorders,
                margins: { top: 50, bottom: 50, left: 80, right: 80 },
                children: [new Paragraph({ children: [runProps("Объективность оценок", { size: 20, bold: true })] })],
              }),
              new TableCell({
                width: { size: 6800, type: WidthType.DXA },
                borders: tBorders,
                margins: { top: 50, bottom: 50, left: 80, right: 80 },
                children: [
                  new Paragraph({ children: [runProps("До: зависит от инспектора", { size: 20 })] }),
                  new Paragraph({ children: [runProps("После: единая линейка измерений", { size: 20, color: "008000", bold: true })] }),
                ],
              }),
            ],
          }),
        ],
      }),

      new Paragraph({ spacing: { before: 300, after: 300 } }),

      // --- Раздел 6 ---
      new Paragraph({
        children: [runProps("6. Порядок внедрения", { size: 26, bold: true })],
        heading: HeadingLevel.HEADING_1,
        spacing: { after: 160 },
      }),

      new Paragraph({
        children: [runProps("Ожидаемый срок: 10 недель. Этапы:", { size: 22 })],
        spacing: { after: 160 },
      }),

      [
        { num: "Недели 1–2", title: "Фундамент", desc: "Предприятия, роли, чек-листы" },
        { num: "Недели 3–4", title: "Планирование", desc: "Распределение по подразделениям" },
        { num: "Недели 5–6", title: "Мобильное", desc: "Офлайн-чек-листы, камера, синхронизация" },
        { num: "Недели 7–8", title: "Отчётность", desc: "Акты, презентации, PDF" },
        { num: "Недели 9–10", title: "Завершение", desc: "QA, тестирование, деплой" },
      ].map((stage) =>
        new Paragraph({
          children: [
            runProps(stage.num + ". ", { size: 22, bold: true }),
            runProps(stage.title + ": ", { size: 22, bold: true }),
            runProps(stage.desc, { size: 22 }),
          ],
          spacing: { after: 120 },
        })
      ),

      new Paragraph({ spacing: { before: 300 } }),

      // --- Раздел 7 ---
      new Paragraph({
        children: [runProps("7. Заключение", { size: 26, bold: true })],
        heading: HeadingLevel.HEADING_1,
        spacing: { before: 300, after: 160 },
      }),

      new Paragraph({
        children: [runProps("Внедрение системы Inspectra позволит:", { size: 22 })],
        spacing: { after: 160 },
      }),

      new Paragraph({
        numbering: { reference: "bullets", level: 0 },
        children: [runProps("Повысить объективность и единообразие оценок безопасности на всех предприятиях", { size: 22 })],
        spacing: { after: 100 },
      }),
      new Paragraph({
        numbering: { reference: "bullets", level: 0 },
        children: [runProps("Сократить время на формирование отчётной документации более чем на 85 %", { size: 22 })],
        spacing: { after: 100 },
      }),
      new Paragraph({
        numbering: { reference: "bullets", level: 0 },
        children: [runProps("Обеспечить прозрачный контроль выполнения планов инспекций", { size: 22 })],
        spacing: { after: 100 },
      }),
      new Paragraph({
        numbering: { reference: "bullets", level: 0 },
        children: [runProps("Снизить риски штрафов за счёт нормативного обоснования нарушений", { size: 22 })],
        spacing: { after: 100 },
      }),
      new Paragraph({
        numbering: { reference: "bullets", level: 0 },
        children: [runProps("Обеспечить непрерывность работы без интернета на площадке", { size: 22 })],
        spacing: { after: 300 },
      }),

      new Paragraph({
        children: [
          runProps("Прошу рассмотреть данное предложение и дать поручение на внедрение системы Inspectra.", { size: 22, bold: true }),
        ],
        spacing: { before: 200, after: 400 },
      }),

      // Подпись
      new Paragraph({
        children: [
          runProps("Дата: ________________", { size: 22 }),
          runProps("\t\t\tПодпись / Ф.И.О.", { size: 22, bold: true }),
        ],
        tabStops: [{ type: TabStopType.RIGHT, position: TabStopPosition.MAX }],
      }),
    ],
  }],
  numbering: {
    config: [
      {
        reference: "bullets",
        levels: [
          {
            level: 0,
            format: LevelFormat.BULLET,
            text: "\u2022",
            alignment: AlignmentType.LEFT,
            style: { paragraph: { indent: { left: 720, hanging: 360 } } },
          },
        ],
      },
    ],
  },
});

Packer.toBuffer(doc)
  .then((buffer) => {
    const path = "C:\\Users\\Александр\\Inspectra\\dokladnaya_zapiska.docx";
    fs.writeFileSync(path, buffer);
    console.log("DOCX saved: " + path);
    console.log("Size: " + buffer.length + " bytes");
  })
  .catch((err) => {
    console.error("Error:", err);
  });
