// Допоміжні функції для побудови пояснювальної записки (вимоги до оформлення КП: TNR 14, інтервал 1,5, поля 30/10/20/20 мм)
const fs = require("fs");
const d = require("docx");
const {
  Paragraph, TextRun, ImageRun, Table, TableRow, TableCell, WidthType, AlignmentType,
  BorderStyle, ShadingType, HeadingLevel, PageBreak, VerticalAlign, LineRuleType, TabStopType, LeaderType,
} = d;

const FONT = "Times New Roman";
const MONO = "Courier New";
const TEXT_W = 9638; // ширина тексту, DXA (A4 - 25 мм - 15 мм)
const LINE15 = { line: 360, lineRule: LineRuleType.AUTO };
const LINE1 = { line: 240, lineRule: LineRuleType.AUTO };

let figNo = {}, tblNo = {}, curSection = "0";
const counters = { fig: 0, tbl: 0 };
function setSection(s) { curSection = String(s); }
const INT = 480; // один інтервал основного тексту (1,5 для 14 пт), twips
let afterH1 = false;      // true, якщо попереднім елементом був заголовок розділу
let pendingH3 = null;     // заголовок пункту, що друкується в підбір до наступного абзацу
const tocEntries = [];    // реєстр заголовків для змісту: {level, text, key}
function reset() { afterH1 = false; }
function nextFig() { figNo[curSection] = (figNo[curSection] || 0) + 1; counters.fig++; return `${curSection}.${figNo[curSection]}`; }
function nextTbl() { tblNo[curSection] = (tblNo[curSection] || 0) + 1; counters.tbl++; return `${curSection}.${tblNo[curSection]}`; }

// Розбір простої розмітки: **жирний**, `моноширинний`, [[жовта плашка]]
function runs(text, base = {}) {
  const out = [];
  const re = /(\*\*[^*]+\*\*|`[^`]+`|\[\[[^\]]+\]\])/g;
  let last = 0, m;
  while ((m = re.exec(text))) {
    if (m.index > last) out.push(new TextRun({ text: text.slice(last, m.index), font: FONT, ...base }));
    const t = m[0];
    if (t.startsWith("**")) out.push(new TextRun({ text: t.slice(2, -2), bold: true, font: FONT, ...base }));
    else if (t.startsWith("`")) out.push(new TextRun({ text: t.slice(1, -1), font: MONO, size: base.size ? base.size - 2 : 26, ...(base.bold ? { bold: true } : {}) }));
    else out.push(new TextRun({ text: t.slice(2, -2), highlight: "yellow", bold: true, font: FONT, ...base }));
    last = m.index + t.length;
  }
  if (last < text.length) out.push(new TextRun({ text: text.slice(last), font: FONT, ...base }));
  return out;
}

function P(text, opt = {}) {
  let kids = runs(text, opt.run || {});
  if (pendingH3 && !opt.noIndent) {
    // заголовок пункту: маленькими літерами, у розрядці, в підбір до тексту, з крапкою в кінці
    kids = [new TextRun({ text: pendingH3 + ". ", bold: true, font: FONT, characterSpacing: 20 }), ...kids];
    pendingH3 = null;
  }
  reset();
  return new Paragraph({
    children: kids,
    alignment: opt.align || AlignmentType.JUSTIFIED,
    indent: opt.noIndent ? undefined : { firstLine: 709 },
    spacing: { ...LINE15, before: opt.before || 0, after: opt.after || 0 },
    keepNext: opt.keepNext,
    pageBreakBefore: opt.pageBreakBefore,
  });
}
function center(text, opt = {}) {
  reset();
  return new Paragraph({
    children: runs(text, opt.run || {}),
    alignment: AlignmentType.CENTER,
    spacing: { ...(opt.single ? LINE1 : LINE15), before: opt.before || 0, after: opt.after || 0 },
    pageBreakBefore: opt.pageBreakBefore,
  });
}
// Заголовок структурного елемента / розділу: по центру, прописними, з нової сторінки
function H1(text, opt = {}) {
  tocEntries.push({ level: 1, text: text.toUpperCase() });
  afterH1 = true;
  return new Paragraph({
    heading: HeadingLevel.HEADING_1,
    children: [new TextRun({ text: text.toUpperCase(), bold: true, font: FONT, size: 28 })],
    alignment: AlignmentType.CENTER,
    pageBreakBefore: opt.noBreak ? false : true,
    spacing: { ...LINE15, before: 0, after: INT },
    keepNext: true,
  });
}
// Заголовок підрозділу: з абзацного відступу, маленькими літерами; від заголовка розділу - 1 інтервал, до тексту - 2 інтервали
function H2(text) {
  tocEntries.push({ level: 2, text });
  const first = afterH1;
  afterH1 = false;
  return new Paragraph({
    heading: HeadingLevel.HEADING_2,
    children: [new TextRun({ text, bold: true, font: FONT, size: 28 })],
    indent: { firstLine: 709 },
    alignment: AlignmentType.LEFT,
    spacing: { ...LINE15, before: first ? 0 : INT, after: 2 * INT },
    keepNext: true,
  });
}
// Заголовок пункту: друкується в підбір до наступного абзацу (див. P)
function H3(text) {
  reset();
  pendingH3 = text;
  return { blocks: [] };
}
// Перелік із дефісом (перший рівень) або з літерою а), б) ...
function list(items, kind = "dash") {
  reset();
  return items.map((t, i) => new Paragraph({
    children: runs((kind === "letter" ? "абвгдежиклмнпрстуфхцшщюя"[i] + ") " : "- ") + t),
    alignment: AlignmentType.JUSTIFIED,
    indent: { firstLine: 709 },
    spacing: LINE15,
  }));
}
function numbered(items) {
  reset();
  return items.map((t, i) => new Paragraph({
    children: runs(`${i + 1}) ${t}`), alignment: AlignmentType.JUSTIFIED,
    indent: { firstLine: 709 }, spacing: LINE15,
  }));
}

const thin = { style: BorderStyle.SINGLE, size: 4, color: "000000" };
const borders = { top: thin, bottom: thin, left: thin, right: thin };

function cell(text, w, opt = {}) {
  const paras = String(text).split("\n").map((line) => new Paragraph({
    children: runs(line, { size: opt.size || 24, bold: opt.bold }),
    alignment: opt.align || AlignmentType.LEFT,
    spacing: LINE1,
  }));
  return new TableCell({
    children: paras,
    width: { size: w, type: WidthType.DXA },
    borders,
    margins: { top: 40, bottom: 40, left: 80, right: 80 },
    verticalAlign: VerticalAlign.CENTER,
    shading: opt.shade ? { fill: opt.shade, type: ShadingType.CLEAR, color: "auto" } : undefined,
  });
}
// Таблиця з підписом «Таблиця N.M - Назва» зліва над таблицею
function table(caption, headers, rows, widths, opt = {}) {
  reset();
  const total = widths.reduce((a, b) => a + b, 0);
  const scale = TEXT_W / total;
  const ws = widths.map((w) => Math.floor(w * scale));
  ws[ws.length - 1] += TEXT_W - ws.reduce((a, b) => a + b, 0);
  const num = opt.noNumber ? null : nextTbl();
  const size = opt.size || 24;
  const trs = [new TableRow({
    tableHeader: true,
    children: headers.map((h, i) => cell(h, ws[i], { bold: true, align: AlignmentType.CENTER, size })),
  })];
  rows.forEach((r) => trs.push(new TableRow({
    cantSplit: true,
    children: r.map((c, i) => cell(c, ws[i], { size, bold: opt.boldRows && opt.boldRows(r) })),
  })));
  return {
    num,
    blocks: [
      ...(num ? [new Paragraph({ children: runs(`Таблиця ${num} - ${caption}`), spacing: { ...LINE15, before: 120 }, keepNext: true })] : []),
      new Table({ width: { size: TEXT_W, type: WidthType.DXA }, columnWidths: ws, rows: trs }),
      new Paragraph({ children: [], spacing: { line: 240, after: 60 } }),
    ],
  };
}
function pngSize(file) {
  const b = fs.readFileSync(file);
  return { w: b.readUInt32BE(16), h: b.readUInt32BE(20) };
}
// Рисунок: зображення по центру, під ним «Рисунок N.M - Назва»
function figure(file, caption, widthCm = 16.5, maxHcm = 22) {
  reset();
  const { w, h } = pngSize(file);
  let wpx = widthCm / 2.54 * 96;
  let hpx = wpx * h / w;
  const maxH = maxHcm / 2.54 * 96;
  if (hpx > maxH) { hpx = maxH; wpx = hpx * w / h; }
  const num = nextFig();
  return {
    num,
    blocks: [
      new Paragraph({
        children: [new ImageRun({ type: "png", data: fs.readFileSync(file), transformation: { width: Math.round(wpx), height: Math.round(hpx) } })],
        alignment: AlignmentType.CENTER, spacing: { before: 120, after: 60 }, keepNext: true,
      }),
      new Paragraph({ children: runs(`Рисунок ${num} - ${caption}`), alignment: AlignmentType.CENTER, spacing: { ...LINE15, after: 120 } }),
    ],
  };
}
// Лістинг коду: моноширинний 9 пт, одинарний інтервал
function code(text, size = 18) {
  reset();
  return text.replace(/\t/g, "    ").split("\n").map((line) => new Paragraph({
    children: [new TextRun({ text: line.length ? line : " ", font: MONO, size })],
    spacing: { line: 240, lineRule: LineRuleType.AUTO, before: 0, after: 0 },
  }));
}
function placeholder(text) {
  return new Paragraph({
    children: [new TextRun({ text, bold: true, highlight: "yellow", font: FONT, size: 26 })],
    alignment: AlignmentType.CENTER, spacing: { ...LINE15, before: 120, after: 120 },
  });
}
function pageBreak() { return new Paragraph({ children: [new PageBreak()] }); }

module.exports = {
  d, FONT, MONO, TEXT_W, LINE15, LINE1, P, center, H1, H2, H3, list, numbered, table, figure, code,
  placeholder, pageBreak, runs, setSection, counters, tocEntries, INT,
  TabStopType, LeaderType,
};
