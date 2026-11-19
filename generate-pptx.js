const PptxGenJS = require("pptxgenjs");

// ─── Palette ──────────────────────────────────────────────
const C = {
  dark:      "071E35",
  white:     "FFFFFF",
  accent:    "00C9A7",
  secondary: "39A0DC",
  muted:     "6B7B8D",
  gold:      "F5B041",
  text:      "1E2D3D",
};

const pptx = new PptxGenJS();
pptx.defineLayout({ name: "CUSTOM", width: 10, height: 7.5 });
pptx.layout = "CUSTOM";

// Safe area: x from 0.5 to 9.5, y from 0.5 to 7.0
const SAFE = { left: 0.5, right: 9.5, top: 0.5, bottom: 7.0 };

// ─── Helpers ──────────────────────────────────────────────

function getSpacing(fontSize) {
  if (fontSize > 18) return 1.0;
  if (fontSize <= 14) return 0.95;
  return 0.9;
}

function addTitle(slide, text, y, fontSize) {
  slide.addText(text, {
    x: SAFE.left, y, w: 9, h: 0.55,
    fontSize: fontSize || 30,
    fontFace: "Georgia",
    bold: true,
    color: C.dark,
    align: "center",
    lineSpacingMultiple: getSpacing(fontSize || 30),
  });
}

// ════════════════════════════════════════════════════════════
// Слайд 1 — Титульный (тёмный)
// ════════════════════════════════════════════════════════════
let s = pptx.addSlide();
s.addShape("rect", { x: 0, y: 0, w: "100%", h: "100%", fill: { color: C.dark } });

s.addText("Inspectra", {
  x: 0.5, y: 1.7, w: 9, h: 1.0,
  fontSize: 44, fontFace: "Georgia", bold: true, color: C.white,
  align: "center", lineSpacingMultiple: 1.0,
});

s.addText("Стандартизированная система\nинспекций производственной безопасности", {
  x: 0.5, y: 2.9, w: 9, h: 0.9,
  fontSize: 20, fontFace: "Calibri", italic: true, color: C.accent,
  align: "center", lineSpacingMultiple: 1.1,
});

// Три карточки внизу (отступ снизу 1.1")
const cardH = 0.85;
const cardY = 7.0 - 1.1 - cardH; // 5.05
const cards = [
  { val: "8 типов чек-листов", sub: "из «Патруля безопасности»" },
  { val: "Единые стандарты", sub: "на всех предприятиях" },
  { val: "Автоматические отчёты", sub: "без ручного труда" },
];
cards.forEach((c, i) => {
  const cardW = 2.8;
  const x = SAFE.left + (9 - 3 * cardW) / 2 + i * cardW;
  s.addShape("rect", {
    x, y: cardY, w: cardW, h: cardH, rectRadius: 0.08,
    fill: { color: "142740" },
  });
  s.addText(c.val, {
    x: x + 0.15, y: cardY + 0.12, w: cardW - 0.3, h: 0.4,
    fontSize: 13, fontFace: "Calibri", bold: true, color: C.white,
    align: "center", lineSpacingMultiple: 1.0,
  });
  s.addText(c.sub, {
    x: x + 0.15, y: cardY + 0.52, w: cardW - 0.3, h: 0.25,
    fontSize: 11, fontFace: "Calibri", color: C.muted,
    align: "center", lineSpacingMultiple: 0.95,
  });
});

// ════════════════════════════════════════════════════════════
// Слайд 2 — Проблема (светлый, сетка 2x2)
// ════════════════════════════════════════════════════════════
s = pptx.addSlide();
s.addShape("rect", { x: 0, y: 0, w: "100%", h: "100%", fill: { color: C.white } });
addTitle(s, 'Зачем нам это нужно?', 0.5, 30);

const problems = [
  { title: "Субъективный подход", desc: "Разные инспекторы видят одно и то же по-разному.\nНет единых критериев." },
  { title: "Бумажные чек-листы", desc: "Данные теряются, акты формируются днями,\nнет аналитики." },
  { title: "Нет прозрачного плана", desc: "Руководитель не видит реального\nвыполнения проверок." },
  { title: "Человеческий фактор", desc: "Надёжность зависит от опытности\nконкретного инспектора." },
];

problems.forEach((p, i) => {
  const col = i % 2;
  const row = Math.floor(i / 2);
  const cardW = 4.2;
  const cardH = 2.6;
  const gap = 0.4;
  const x = SAFE.left + col * (cardW + gap);
  const y = 1.35 + row * (cardH + gap);

  s.addShape("rect", {
    x, y, w: cardW, h: cardH, rectRadius: 0.08,
    fill: { color: C.white },
    line: { color: "E0E5EA", width: 1 },
  });
  s.addShape("rect", {
    x, y, w: cardW, h: 0.06, rectRadius: 0.08,
    fill: { color: C.accent },
  });
  s.addText(p.title, {
    x: x + 0.2, y: y + 0.2, w: cardW - 0.4, h: 0.45,
    fontSize: 14, fontFace: "Georgia", bold: true, color: C.dark,
    align: "center", lineSpacingMultiple: 1.0,
  });
  s.addText(p.desc, {
    x: x + 0.2, y: y + 0.75, w: cardW - 0.4, h: 1.6,
    fontSize: 12, fontFace: "Calibri", color: C.text,
    align: "center", lineSpacingMultiple: 1.0,
  });
});

// ════════════════════════════════════════════════════════════
// Слайд 3 — Решение (светлый, три колонки)
// ════════════════════════════════════════════════════════════
s = pptx.addSlide();
s.addShape("rect", { x: 0, y: 0, w: "100%", h: "100%", fill: { color: C.white } });
addTitle(s, "Inspectra: единая система инспекций", 0.5, 30);

const solutions = [
  { icon: "📋", color: C.accent, title: "Формализация", desc: "Чек-листы из «Патруля безопасности» — стандартизированные критерии,\nприменяемые на всех предприятиях." },
  { icon: "⚖️", color: C.secondary, title: "Объективность", desc: "Измерение показателей «одной линейкой». Результат не зависит\nот того, кто проводит инспекцию." },
  { icon: "📄", color: C.gold, title: "Автоматизация", desc: "Акты, докладные, презентации — формируются\nавтоматически за секунды." },
];

const colW = 2.75;
const colH = 3.4;
const colGap = 0.6;
const totalW = 3 * colW + 2 * colGap;
const startX = SAFE.left + (9 - totalW) / 2;

solutions.forEach((sol, i) => {
  const x = startX + i * (colW + colGap);
  const y = 1.35;

  s.addShape("rect", {
    x, y, w: colW, h: colH, rectRadius: 0.08,
    fill: { color: C.white },
    line: { color: "E0E5EA", width: 1 },
  });
  s.addShape("rect", {
    x, y, w: colW, h: 0.06, rectRadius: 0.08,
    fill: { color: sol.color },
  });
  // Круг с иконкой
  const iconCX = x + (colW - 0.8) / 2;
  s.addShape("ellipse", {
    x: iconCX, y: y + 0.35, w: 0.8, h: 0.8,
    fill: { color: sol.color },
  });
  s.addText(sol.icon, {
    x: iconCX, y: y + 0.38, w: 0.8, h: 0.75,
    fontSize: 30, align: "center", valign: "middle",
  });
  s.addText(sol.title, {
    x: x + 0.2, y: y + 1.4, w: colW - 0.4, h: 0.4,
    fontSize: 14, fontFace: "Georgia", bold: true, color: C.dark,
    align: "center", lineSpacingMultiple: 1.0,
  });
  s.addText(sol.desc, {
    x: x + 0.2, y: y + 1.95, w: colW - 0.4, h: 1.3,
    fontSize: 12, fontFace: "Calibri", color: C.text,
    align: "center", lineSpacingMultiple: 1.0,
  });
});

// ════════════════════════════════════════════════════════════
// Слайд 4 — Стандартизация (светлый)
// ════════════════════════════════════════════════════════════
s = pptx.addSlide();
s.addShape("rect", { x: 0, y: 0, w: "100%", h: "100%", fill: { color: C.white } });
addTitle(s, "Единые стандарты на всех предприятиях", 0.5, 28);

// Левый блок: Чек-лист
const ckX = SAFE.left + 0.1;
const ckY = 1.55;
const ckW = 2.9;
const ckH = 2.8;
s.addShape("rect", {
  x: ckX, y: ckY, w: ckW, h: ckH, rectRadius: 0.08,
  fill: { color: C.accent },
});
s.addText("Чек-лист\n«Патруль безопасности»", {
  x: ckX + 0.2, y: ckY + 0.6, w: ckW - 0.4, h: 1.6,
  fontSize: 15, fontFace: "Georgia", bold: true, color: C.white,
  align: "center", lineSpacingMultiple: 1.1,
});

// Стрелка
const arrowX = ckX + ckW + 0.25;
s.addText("→", {
  x: arrowX, y: ckY + ckH / 2 - 0.22, w: 0.4, h: 0.45,
  fontSize: 22, fontFace: "Calibri", bold: true, color: C.muted,
  align: "center", valign: "middle",
});

// Правые блоки: предприятия
const entW = 1.9;
const entH = 1.1;
const entGap = 0.3;
const rightStartX = arrowX + 0.45;
const rightY = ckY + (ckH - entH) / 2;

for (let i = 0; i < 3; i++) {
  const ex = rightStartX + i * (entW + entGap);
  s.addShape("rect", {
    x: ex, y: rightY, w: entW, h: entH, rectRadius: 0.08,
    fill: { color: C.white },
    line: { color: C.dark, width: 2 },
  });
  s.addText(`Предприятие ${i + 1}`, {
    x: ex + 0.1, y: rightY + 0.3, w: entW - 0.2, h: 0.5,
    fontSize: 12, fontFace: "Georgia", bold: true, color: C.dark,
    align: "center", lineSpacingMultiple: 1.0,
  });
}

// Подпись внизу
s.addText("Одни и те же критерии, одни и те же вопросы,\nодна и та же система оценок", {
  x: SAFE.left, y: 5.0, w: 9, h: 0.6,
  fontSize: 13, fontFace: "Calibri", color: C.muted,
  align: "center", lineSpacingMultiple: 1.0,
});

// ════════════════════════════════════════════════════════════
// Слайд 5 — Ключевые возможности (светлый, сетка 3x2)
// ════════════════════════════════════════════════════════════
s = pptx.addSlide();
s.addShape("rect", { x: 0, y: 0, w: "100%", h: "100%", fill: { color: C.white } });
addTitle(s, "Что умеет Inspectra", 0.5, 30);

const features = [
  { title: "Офлайн-работа", desc: "Инспекторы работают без интернета" },
  { title: "8 видов работ", desc: "Ремонтные, огневые, на высоте, газоопасные,\nземляные, подъёмные, электроустановки" },
  { title: "Акты за секунды", desc: "Нарушение + нормативная ссылка\n= готовый акт" },
  { title: "Планирование", desc: "План инспекций на месяц с\nраспределением по подразделениям" },
  { title: "Нормативная привязка", desc: "Каждый пункт — со ссылкой\nна ГОСТ / СП / ФЗ" },
  { title: "Фотоматериалы", desc: "Обязательная фотофиксация\nнарушений" },
];

const fCardW = 2.85;
const fCardH = 2.6;
const fGapX = 0.4;
const fGapY = 0.35;
const fTotalW = 3 * fCardW + 2 * fGapX;
const fStartX = SAFE.left + (9 - fTotalW) / 2;

features.forEach((f, i) => {
  const col = i % 3;
  const row = Math.floor(i / 3);
  const x = fStartX + col * (fCardW + fGapX);
  const y = 1.35 + row * (fCardH + fGapY);

  s.addShape("rect", {
    x, y, w: fCardW, h: fCardH, rectRadius: 0.08,
    fill: { color: C.white },
    line: { color: "E0E5EA", width: 1 },
  });
  s.addShape("rect", {
    x, y, w: fCardW, h: 0.06, rectRadius: 0.08,
    fill: { color: C.accent },
  });
  s.addText(f.title, {
    x: x + 0.15, y: y + 0.2, w: fCardW - 0.3, h: 0.45,
    fontSize: 13, fontFace: "Georgia", bold: true, color: C.dark,
    align: "center", lineSpacingMultiple: 1.0,
  });
  s.addText(f.desc, {
    x: x + 0.15, y: y + 0.7, w: fCardW - 0.3, h: 1.7,
    fontSize: 11, fontFace: "Calibri", color: C.text,
    align: "center", lineSpacingMultiple: 1.0,
  });
});

// ════════════════════════════════════════════════════════════
// Слайд 6 — Автоматическая отчётность (светлый, три карточки)
// ════════════════════════════════════════════════════════════
s = pptx.addSlide();
s.addShape("rect", { x: 0, y: 0, w: "100%", h: "100%", fill: { color: C.white } });
addTitle(s, "Отчёты формируются автоматически", 0.5, 30);

const reports = [
  { title: "Акт проверки", desc: "Формируется сразу после завершения\nинспекции. Нарушения + нормативные\nссылки + фото.", color: C.accent },
  { title: "Еженедельная\nпрезентация", desc: "Каждый четверг — за прошлую неделю.\nДиаграммы, статистика,\nкритические нарушения.", color: C.secondary },
  { title: "Ежемесячный отчёт", desc: "1-го числа. Сводка по каждому\nпредприятию и каждому инспектору.", color: C.gold },
];

const rCardW = 2.9;
const rCardH = 3.6;
const rGap = 0.5;
const rTotalW = 3 * rCardW + 2 * rGap;
const rStartX = SAFE.left + (9 - rTotalW) / 2;
const rY = 1.35;

reports.forEach((r, i) => {
  const x = rStartX + i * (rCardW + rGap);
  s.addShape("rect", {
    x, y: rY, w: rCardW, h: rCardH, rectRadius: 0.08,
    fill: { color: C.white },
    line: { color: "E0E5EA", width: 1 },
  });
  s.addShape("rect", {
    x, y: rY, w: rCardW, h: 0.06, rectRadius: 0.08,
    fill: { color: r.color },
  });
  s.addText(r.title, {
    x: x + 0.2, y: rY + 0.3, w: rCardW - 0.4, h: 0.7,
    fontSize: 15, fontFace: "Georgia", bold: true, color: r.color,
    align: "center", lineSpacingMultiple: 1.0,
  });
  s.addText(r.desc, {
    x: x + 0.2, y: rY + 1.1, w: rCardW - 0.4, h: 2.3,
    fontSize: 12, fontFace: "Calibri", color: C.text,
    align: "center", lineSpacingMultiple: 1.0,
  });
});

// ════════════════════════════════════════════════════════════
// Слайд 7 — Дорожная карта (светлый)
// ════════════════════════════════════════════════════════════
s = pptx.addSlide();
s.addShape("rect", { x: 0, y: 0, w: "100%", h: "100%", fill: { color: C.white } });
addTitle(s, "План реализации — 10 недель", 0.5, 30);

const sprints = [
  { time: "Недели 1–2", title: "Фундамент", desc: "Предприятия, роли,\nчек-листы" },
  { time: "Недели 3–4", title: "Планирование", desc: "Распределение по\nподразделениям" },
  { time: "Недели 5–6", title: "Мобильное", desc: "Офлайн-чек-листы,\nкамера, синхронизация" },
  { time: "Недели 7–8", title: "Отчётность", desc: "Акты, презентации,\nPDF" },
  { time: "Недели 9–10", title: "Завершение", desc: "QA, тестирование,\nдеплой" },
];

const sCardW = 1.6;
const sCardH = 1.7;
const sGap = 0.3;
const sTotalW = 5 * sCardW + 4 * sGap;
const sStartX = SAFE.left + (9 - sTotalW) / 2;
const sY = 1.4;
const sColors = [C.dark, C.secondary, C.accent, C.gold, C.muted];

sprints.forEach((sp, i) => {
  const x = sStartX + i * (sCardW + sGap);
  s.addShape("rect", {
    x, y: sY, w: sCardW, h: sCardH, rectRadius: 0.08,
    fill: { color: C.white },
    line: { color: "E0E5EA", width: 1 },
  });
  s.addShape("rect", {
    x, y: sY, w: sCardW, h: 0.06, rectRadius: 0.08,
    fill: { color: sColors[i] },
  });
  s.addText(sp.time, {
    x: x + 0.08, y: sY + 0.2, w: sCardW - 0.16, h: 0.25,
    fontSize: 9, fontFace: "Calibri", bold: true, color: C.accent,
    align: "center", lineSpacingMultiple: 0.95,
  });
  s.addText(sp.title, {
    x: x + 0.08, y: sY + 0.5, w: sCardW - 0.16, h: 0.4,
    fontSize: 13, fontFace: "Georgia", bold: true, color: C.dark,
    align: "center", lineSpacingMultiple: 1.0,
  });
  s.addText(sp.desc, {
    x: x + 0.08, y: sY + 0.95, w: sCardW - 0.16, h: 0.65,
    fontSize: 10, fontFace: "Calibri", color: C.text,
    align: "center", lineSpacingMultiple: 0.95,
  });

  // Стрелка
  if (i < sprints.length - 1) {
    const ax = x + sCardW + 0.03;
    s.addText("→", {
      x: ax, y: sY + 0.7, w: 0.25, h: 0.3,
      fontSize: 14, fontFace: "Calibri", bold: true, color: C.muted,
      align: "center", valign: "middle",
    });
  }
});

// Линия-таймлайн
const tlY = sY + sCardH + 0.2;
const tlX = sStartX - 0.05;
const tlW = sTotalW + 0.1;
s.addShape("rect", {
  x: tlX, y: tlY, w: tlW, h: 0.04,
  fill: { color: C.accent },
});

s.addText("~10 недель до первого релиза", {
  x: SAFE.left, y: tlY + 0.25, w: 9, h: 0.4,
  fontSize: 13, fontFace: "Calibri", bold: true, color: C.text,
  align: "center", lineSpacingMultiple: 1.0,
});

// ════════════════════════════════════════════════════════════
// Слайд 8 — Финальный (тёмный)
// ════════════════════════════════════════════════════════════
s = pptx.addSlide();
s.addShape("rect", { x: 0, y: 0, w: "100%", h: "100%", fill: { color: C.dark } });

s.addText("Inspectra", {
  x: 0.5, y: 1.2, w: 9, h: 1.0,
  fontSize: 44, fontFace: "Georgia", bold: true, color: C.white,
  align: "center", lineSpacingMultiple: 1.0,
});

s.addText("Измеряем безопасность\nодной линейкой", {
  x: 0.5, y: 2.3, w: 9, h: 0.8,
  fontSize: 24, fontFace: "Calibri", italic: true, color: C.accent,
  align: "center", lineSpacingMultiple: 1.1,
});

// Три ключевых результата
const results = ["Объективность", "Стандартизация", "Автоматизация"];
const resCardW = 2.75;
const resCardH = 0.65;
const resGap = 0.5;
const resTotalW = 3 * resCardW + 2 * resGap;
const resStartX = SAFE.left + (9 - resTotalW) / 2;
const resY = 4.8;

results.forEach((r, i) => {
  const x = resStartX + i * (resCardW + resGap);
  s.addShape("rect", {
    x, y: resY, w: resCardW, h: resCardH, rectRadius: 0.08,
    fill: { color: C.accent },
  });
  s.addText(r, {
    x: x + 0.15, y: resY + 0.1, w: resCardW - 0.3, h: 0.45,
    fontSize: 14, fontFace: "Georgia", bold: true, color: C.white,
    align: "center", lineSpacingMultiple: 1.0,
  });
});

// ─── Save ─────────────────────────────────────────────────
const outPath = "C:\\Users\\Александр\\Inspectra\\inspectra-presentation.pptx";
pptx.writeFile({ fileName: outPath }).then(() => {
  console.log("Saved: " + outPath);
}).catch((err) => {
  console.error("Error:", err);
});
