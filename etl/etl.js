// ETL: dyqani_oltp + data/cmimet_furnitoreve.csv -> dyqani_dw
// Kerkon sql/08_dw.sql. Ekzekutohet nga folderi dyqani: node etl/etl.js
import { readFile } from 'node:fs/promises';
import { lidhu } from './lidhja.js';

// ---------------- Burimi 2: CSV (lexim dhe pastrim) ----------------
const lexoCsv = async (skuTeNjohura) => {
  const teksti = await readFile('data/cmimet_furnitoreve.csv', 'utf8');
  const linjat = teksti.split(/\r?\n/).slice(1).filter((l) => l.trim() !== '');
  const pare = new Set();
  const cmimet = new Map(); // sku -> lista e cmimeve te vlefshme
  const refuzuar = [];

  for (const linja of linjat) {
    const [skuBruto = '', furnitori = '', cmimiBruto = ''] = linja.split(';');
    const sku = skuBruto.trim().toUpperCase();
    const tekstCmimi = cmimiBruto.trim().replace(',', '.');
    const cmimi = Number(tekstCmimi);
    const celesi = `${sku};${furnitori.trim()}`;
    let arsyeja = null;

    if (!skuTeNjohura.has(sku)) arsyeja = 'SKU e panjohur';
    else if (tekstCmimi === '') arsyeja = 'cmimi mungon';
    else if (!Number.isFinite(cmimi)) arsyeja = 'cmimi nuk eshte numer';
    else if (cmimi <= 0) arsyeja = 'cmimi jo pozitiv';
    else if (pare.has(celesi)) arsyeja = 'rresht i dyfishte';

    if (arsyeja) {
      refuzuar.push({ linja, arsyeja });
      continue;
    }
    pare.add(celesi);
    if (!cmimet.has(sku)) cmimet.set(sku, []);
    cmimet.get(sku).push(cmimi);
  }
  return { hyrese: linjat.length, cmimet, refuzuar };
};

const mesatarja = (lista) => lista.reduce((a, b) => a + b, 0) / lista.length;

// INSERT ose UPDATE: riekzekutimi nuk krijon dublikime.
const ngarko = async (lidhja, tabela, kolonat, rreshtat) => {
  const perditeso = kolonat.map((k) => `${k} = VALUES(${k})`).join(', ');
  for (let i = 0; i < rreshtat.length; i += 500) {
    await lidhja.query(
      `INSERT INTO dyqani_dw.${tabela} (${kolonat.join(', ')}) VALUES ? ON DUPLICATE KEY UPDATE ${perditeso}`,
      [rreshtat.slice(i, i + 500)],
    );
  }
};

const ekzekuto = async (lidhja) => {
  await lidhja.query('USE dyqani_dw');
  // ---------------- Extract (burimi 1: OLTP) ----------------
  const [produktet] = await lidhja.query(`
    SELECT p.produkt_id, p.sku, p.emri, k.emri AS kategoria, AVG(pf.cmimi_blerjes) AS cmimi_oltp
    FROM dyqani_oltp.produktet p
    JOIN dyqani_oltp.kategorite k ON k.kategori_id = p.kategori_id
    LEFT JOIN dyqani_oltp.produkt_furnitor pf ON pf.produkt_id = p.produkt_id
    GROUP BY p.produkt_id, p.sku, p.emri, k.emri`);
  const [deget] = await lidhja.query('SELECT dege_id, emri, qyteti FROM dyqani_oltp.deget');
  const [klientet] = await lidhja.query('SELECT klient_id, emri, mbiemri, qyteti FROM dyqani_oltp.klientet');
  const [artikujt] = await lidhja.query(`
    SELECT a.shitje_id, a.produkt_id, a.sasia, a.cmimi_njesi, a.zbritja,
           s.dege_id, s.klient_id, s.statusi,
           DATE_FORMAT(s.data_shitjes, '%Y-%m-%d') AS data
    FROM dyqani_oltp.artikujt_shitjes a
    JOIN dyqani_oltp.shitjet s ON s.shitje_id = a.shitje_id`);

  // ---------------- Transform ----------------
  const csv = await lexoCsv(new Set(produktet.map((p) => p.sku.toUpperCase())));
  const kostot = new Map(); // produkt_id -> cmimi i blerjes
  for (const p of produktet) {
    const ngaCsv = csv.cmimet.get(p.sku.toUpperCase());
    const kosto = ngaCsv ? mesatarja(ngaCsv) : p.cmimi_oltp;
    if (kosto === null) throw new Error(`Produkti ${p.sku} nuk ka cmim blerjeje.`);
    kostot.set(p.produkt_id, Number(Number(kosto).toFixed(2)));
  }

  // Shitjet e anuluara nuk llogariten si te ardhura.
  const vlefshem = artikujt.filter((a) => a.statusi !== 'e_anuluar');
  const koha = new Map();
  const faktet = vlefshem.map((a) => {
    const kohaId = Number(a.data.replaceAll('-', ''));
    const [viti, muaji, dita] = a.data.split('-').map(Number);
    koha.set(kohaId, [kohaId, a.data, dita, muaji, Math.ceil(muaji / 3), viti]);

    // Llogaritet ne cent, qe te mos kete gabime me presje.
    const bruto = a.sasia * Math.round(Number(a.cmimi_njesi) * 100);
    const neto = Math.round((bruto * (10000 - Math.round(Number(a.zbritja) * 100))) / 10000);
    const kosto = a.sasia * Math.round(kostot.get(a.produkt_id) * 100);
    return [
      a.shitje_id, a.produkt_id, kohaId, a.dege_id, a.klient_id, a.sasia,
      neto / 100, (bruto - neto) / 100, (neto - kosto) / 100,
    ];
  });

  // ---------------- Load (se pari dimensionet, pastaj fakti) ----------------
  await lidhja.beginTransaction();
  await ngarko(lidhja, 'dim_koha', ['koha_id', 'data', 'dita', 'muaji', 'tremujori', 'viti'], [...koha.values()]);
  await ngarko(lidhja, 'dim_produkti', ['produkt_id', 'sku', 'emri', 'kategoria', 'cmimi_blerjes'],
    produktet.map((p) => [p.produkt_id, p.sku, p.emri, p.kategoria, kostot.get(p.produkt_id)]));
  await ngarko(lidhja, 'dim_dega', ['dege_id', 'emri', 'qyteti'],
    deget.map((d) => [d.dege_id, d.emri, d.qyteti]));
  await ngarko(lidhja, 'dim_klienti', ['klient_id', 'emri', 'mbiemri', 'qyteti'],
    klientet.map((k) => [k.klient_id, k.emri, k.mbiemri, k.qyteti]));
  // Nese nje shitje anulohet pas ngarkimit, hiqet nga DW.
  await lidhja.query(`
    DELETE f FROM dyqani_dw.fakt_shitjet f
    JOIN dyqani_oltp.shitjet s ON s.shitje_id = f.shitje_id
    WHERE s.statusi = 'e_anuluar'`);
  await ngarko(lidhja, 'fakt_shitjet',
    ['shitje_id', 'produkt_id', 'koha_id', 'dege_id', 'klient_id', 'sasia', 'te_ardhurat', 'zbritja', 'marzhi'],
    faktet);
  await lidhja.commit();

  // ---------------- Kontrolli ----------------
  console.log('\nRreshtat (hyres / te ngarkuar / te refuzuar)');
  console.log(`  OLTP artikuj: ${artikujt.length} / ${faktet.length} / ${artikujt.length - faktet.length} (te anuluara)`);
  console.log(`  CSV:          ${csv.hyrese} / ${csv.hyrese - csv.refuzuar.length} / ${csv.refuzuar.length}`);
  console.table(csv.refuzuar);

  const [[oltp]] = await lidhja.query(`
    SELECT SUM(a.sasia) AS sasia, SUM(ROUND(a.sasia * a.cmimi_njesi * (100 - a.zbritja) / 100, 2)) AS te_ardhurat
    FROM dyqani_oltp.artikujt_shitjes a
    JOIN dyqani_oltp.shitjet s ON s.shitje_id = a.shitje_id
    WHERE s.statusi <> 'e_anuluar'`);
  const [[dw]] = await lidhja.query(
    'SELECT COUNT(*) AS rreshta, SUM(sasia) AS sasia, SUM(te_ardhurat) AS te_ardhurat FROM dyqani_dw.fakt_shitjet');
  console.log('Krahasimi i totaleve');
  console.table({ OLTP: oltp, DW: { sasia: dw.sasia, te_ardhurat: dw.te_ardhurat } });
  console.log(`Rreshta ne fakt_shitjet: ${dw.rreshta}`);
};

const lidhja = await lidhu();
try {
  await ekzekuto(lidhja);
} catch (gabimi) {
  await lidhja.rollback();
  console.error(`ETL deshtoi: ${gabimi.code ?? ''} ${gabimi.message}`);
  process.exitCode = 1;
} finally {
  await lidhja.end();
}
