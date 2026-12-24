// Variables used by Scriptable.
// These must be at the very top of the file. Do not edit.
// icon-color: deep-blue; icon-glyph: language;

// LockWords: новое английское слово/фраза каждый час, B1–C2.
// Формат строки: [уровень, тип, английский, русский, пример1, пример2]
const PHRASES = /*PHRASES*/[];

const KIND = { w: "word", pv: "phrasal verb", id: "idiom", col: "collocation", s: "phrase" };
const HOUR = 3600 * 1000;

function gcd(a, b) { return b === 0 ? a : gcd(b, a % b); }

// Шаг, взаимно простой с размером списка: часы обходят все фразы без повторов.
const N = PHRASES.length;
let STEP = Math.max(1, Math.floor(N * 0.618));
while (gcd(STEP, N) !== 1) STEP++;

function phraseAt(date) {
  const h = Math.floor(date.getTime() / HOUR);
  const [level, kind, en, ru, ex1, ex2, ipa] = PHRASES[((h % N) * STEP + 7) % N];
  return { level, kind: KIND[kind] || kind, en, ru, ipa: ipa || "", ex: [ex1, ex2].filter(Boolean) };
}

function buildWidget(family, p) {
  const w = new ListWidget();
  w.refreshAfterDate = new Date((Math.floor(Date.now() / HOUR) + 1) * HOUR);

  if (family === "accessoryInline") {
    w.addText(`${p.en} — ${p.ru}`);
    return w;
  }

  if (family === "accessoryCircular") {
    w.addAccessoryWidgetBackground = true;
    const t = w.addText(p.level);
    t.font = Font.boldSystemFont(18);
    t.centerAlignText();
    return w;
  }

  if (family === "accessoryRectangular") {
    const en = w.addText(p.en);
    en.font = Font.boldSystemFont(15);
    en.lineLimit = 1;
    en.minimumScaleFactor = 0.6;
    if (p.ipa) {
      const ipa = w.addText(p.ipa);
      ipa.font = Font.systemFont(11);
      ipa.lineLimit = 1;
      ipa.minimumScaleFactor = 0.6;
      ipa.textOpacity = 0.6;
    }
    const ru = w.addText(p.ru);
    ru.font = Font.systemFont(11);
    ru.lineLimit = 1;
    ru.minimumScaleFactor = 0.7;
    ru.textOpacity = 0.75;
    if (p.ex.length) {
      const ex = w.addText(p.ex[0]);
      ex.font = Font.italicSystemFont(12);
      ex.lineLimit = p.ipa ? 1 : 2;
      ex.minimumScaleFactor = 0.7;
    }
    return w;
  }

  // Виджеты домашнего экрана
  const g = new LinearGradient();
  g.colors = [new Color("#26307a"), new Color("#11143a")];
  g.locations = [0, 1];
  w.backgroundGradient = g;
  w.setPadding(14, 14, 14, 14);

  const meta = w.addText(`${p.level} · ${p.kind}`.toUpperCase());
  meta.font = Font.semiboldSystemFont(10);
  meta.textColor = new Color("#ffffff", 0.55);
  w.addSpacer(6);

  const big = family === "small" ? 17 : 20;
  const en = w.addText(p.en);
  en.font = Font.boldSystemFont(big);
  en.textColor = Color.white();
  en.minimumScaleFactor = 0.5;
  en.lineLimit = 3;
  if (p.ipa) {
    w.addSpacer(2);
    const ipa = w.addText(p.ipa);
    ipa.font = Font.systemFont(12);
    ipa.textColor = new Color("#ffffff", 0.6);
    ipa.minimumScaleFactor = 0.6;
    ipa.lineLimit = 1;
  }
  w.addSpacer(4);

  const ru = w.addText(p.ru);
  ru.font = Font.systemFont(13);
  ru.textColor = new Color("#ffffff", 0.75);
  ru.minimumScaleFactor = 0.6;
  ru.lineLimit = 3;

  for (const line of p.ex.slice(0, family === "small" ? 1 : 2)) {
    w.addSpacer(4);
    const ex = w.addText(line);
    ex.font = Font.italicSystemFont(12);
    ex.textColor = new Color("#ffffff", 0.9);
    ex.minimumScaleFactor = 0.6;
    ex.lineLimit = 2;
  }
  w.addSpacer();
  return w;
}

async function showInApp() {
  const table = new UITable();
  table.showSeparators = true;

  const head = new UITableRow();
  head.isHeader = true;
  head.addText("LockWords", `${N} фраз · полный круг ≈ ${Math.round(N / 24)} дн. · нажми на строку — превью виджета`);
  head.height = 70;
  table.addRow(head);

  const start = Math.floor(Date.now() / HOUR) * HOUR;
  for (let i = 0; i < 24; i++) {
    const d = new Date(start + i * HOUR);
    const p = phraseAt(d);
    const row = new UITableRow();
    row.height = 64;
    const hh = String(d.getHours()).padStart(2, "0");
    const cell = row.addText(p.en, `${i === 0 ? "сейчас" : hh + ":00"} · ${p.level} · ${p.ipa ? p.ipa + " · " : ""}${p.ru}`);
    cell.titleFont = Font.boldSystemFont(16);
    cell.subtitleFont = Font.systemFont(13);
    row.onSelect = () => { buildWidget("medium", p).presentMedium(); };
    row.dismissOnSelect = false;
    table.addRow(row);
  }
  await table.present();
}

if (config.runsInWidget) {
  Script.setWidget(buildWidget(config.widgetFamily, phraseAt(new Date())));
} else {
  await showInApp();
}
Script.complete();
