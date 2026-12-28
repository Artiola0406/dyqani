// seed.js: mbush databazen dyqani_oltp me te dhena sintetike
// Kerkon sql/01_schema.sql. Ekzekutohet nga folderi dyqani: node seed/seed.js
// KUJDES: i fshin te dhenat ekzistuese. faker.seed jep gjithmone te njejtat te dhena.
//
// Lidhet si root, sepse eshte skript administrimi dhe ekzekutohet para 04_users.sql.
// Nese root ka fjalekalim, shtoni SEED_DB_PASSWORD te .env. Aplikacioni perdor app_operator.

import { faker } from '@faker-js/faker';
import dotenv from 'dotenv';
import mysql from 'mysql2/promise';
import { deget, emrat, furnitoret, kategorite, mbiemrat, produktet, qytetet } from './katalogu.js';

dotenv.config({ quiet: true });
faker.seed(20261225);

const NUMRI_SHITJEVE = 1500;
const NUMRI_KLIENTEVE = 200;
const KLIENTE_PA_BLERJE = 12;
const NUMRI_TRANSFERIMEVE = 60;
const MADHESIA_GRUPIT = 500;

const DITA_PARE = Date.UTC(2026, 5, 25);
const DITA_FUNDIT = Date.UTC(2026, 11, 25);
const NDRYSHIMI_CMIMEVE = Date.UTC(2026, 8, 1);
const NJE_DITE = 24 * 60 * 60 * 1000;

// Pesha e shitjeve sipas muajit: rritje ne fillim te shkolles dhe ne fund te vitit.
const PESHA_MUAJIT = { 5: 8, 6: 8, 7: 10, 8: 12, 9: 9, 10: 15, 11: 16 };

// ---------------------------------------------------------------------------
// Ndihmese
// ---------------------------------------------------------------------------

const numer = (min, max) => faker.number.int({ min, max });
const zgjidh = (lista) => faker.helpers.arrayElement(lista);
const zgjidhMePeshe = (lista) => faker.helpers.weightedArrayElement(lista);

// Datat ruhen si tekst, qe ora te mos varet nga zona kohore e kompjuterit.
const siDate = (koha) => new Date(koha).toISOString().slice(0, 10);
const siDateOre = (koha) => new Date(koha).toISOString().slice(0, 19).replace('T', ' ');

const kohaNeDite = (dita) => dita + numer(9 * 3600, 20 * 3600 - 1) * 1000;
const ditaMes = (fillimi, fundi) => fillimi + numer(0, (fundi - fillimi) / NJE_DITE) * NJE_DITE;

const ditetMePeshe = () => {
  const ditet = [];
  for (let dita = DITA_PARE; dita <= DITA_FUNDIT; dita += NJE_DITE) {
    ditet.push({ value: dita, weight: PESHA_MUAJIT[new Date(dita).getUTCMonth()] });
  }
  return ditet;
};

// ---------------------------------------------------------------------------
// Gjenerimi: cdo funksion kthen rreshtat ne rendin e kolonave te INSERT-it
// ---------------------------------------------------------------------------

const gjeneroPunonjesit = () => {
  const rreshtat = [];
  deget.forEach((dega, indeksiDeges) => {
    ['menaxher', 'shites', 'shites', 'shites'].forEach((roli) => {
      const id = rreshtat.length + 1;
      const emri = zgjidh(emrat);
      const mbiemri = zgjidh(mbiemrat);
      rreshtat.push([
        id,
        indeksiDeges + 1,
        emri,
        mbiemri,
        id === 1 ? 'administrator' : roli,
        `${emri}.${mbiemri}${id}@dyqani.example`.toLowerCase(),
        roli === 'menaxher' ? numer(900, 1200) : numer(450, 700),
        siDate(ditaMes(Date.UTC(2022, 0, 1), Date.UTC(2026, 4, 31))),
      ]);
    });
  });
  return rreshtat;
};

const gjeneroKlientet = () =>
  Array.from({ length: NUMRI_KLIENTEVE }, (_, indeksi) => {
    const id = indeksi + 1;
    const emri = zgjidh(emrat);
    const mbiemri = zgjidh(mbiemrat);
    return [
      id,
      emri,
      mbiemri,
      `${emri}.${mbiemri}${id}@example.com`.toLowerCase(),
      `+383 44 000 ${String(id).padStart(3, '0')}`,
      zgjidhMePeshe(qytetet),
      siDateOre(kohaNeDite(ditaMes(Date.UTC(2025, 0, 1), DITA_PARE - NJE_DITE))),
    ];
  });

const gjeneroProduktFurnitor = () =>
  produktet.flatMap((produkti, indeksi) =>
    faker.helpers
      .arrayElements(furnitoret, numer(1, 3))
      .map((furnitori) => [
        indeksi + 1,
        furnitoret.indexOf(furnitori) + 1,
        Math.max(1, Math.round((produkti.cmimi * numer(60, 80)) / 100)),
        numer(3, 21),
      ]),
  );

// Stoku eshte gjendja aktuale. Rreth 10% e rreshtave jane nen minimumin.
const gjeneroStokun = () =>
  deget.flatMap((dega, indeksiDeges) =>
    produktet.map((produkti, indeksi) => {
      const sasiaMinimale = produkti.cmimi > 500 ? 5 : 10;
      const sasia = numer(1, 10) === 1 ? numer(0, sasiaMinimale - 1) : numer(sasiaMinimale, 80);
      return [indeksiDeges + 1, indeksi + 1, sasia, sasiaMinimale];
    }),
  );

const gjeneroArtikujt = (shitjeId, koha) => {
  const teShitshmet = produktet.filter((produkti) => produkti.pesha > 0);
  const zgjedhja = new Set();
  const numriArtikujve = numer(2, 5);
  while (zgjedhja.size < numriArtikujve) {
    zgjedhja.add(zgjidhMePeshe(teShitshmet.map((p) => ({ value: p, weight: p.pesha }))));
  }

  return [...zgjedhja].map((produkti) => {
    // Deri ne shtator disa cmime ishin me te larta: prandaj ruhet cmimi_njesi.
    const cmimiNjesi =
      koha < NDRYSHIMI_CMIMEVE && produkti.cmimi >= 300 ? produkti.cmimi + 20 : produkti.cmimi;
    const zbritja = zgjidhMePeshe([
      { value: 0, weight: 70 },
      { value: 5, weight: 14 },
      { value: 10, weight: 10 },
      { value: 20, weight: 5 },
      { value: 30, weight: 1 },
    ]);
    const sasia = produkti.cmimi >= 300 ? 1 : numer(1, 3);
    return [shitjeId, produktet.indexOf(produkti) + 1, sasia, cmimiNjesi, zbritja];
  });
};

// Llogaritet ne cent, qe te mos kete gabime te numrave me presje.
const totaliNeCent = (artikujt) =>
  artikujt.reduce(
    (shuma, [, , sasia, cmimiNjesi, zbritja]) => shuma + sasia * cmimiNjesi * (100 - zbritja),
    0,
  );

// Rregulli 6: shitja e paguar ka pagesa sa totali, e papaguara me pak, e anuluara asnje.
const gjeneroPagesat = (shitjeId, koha, statusi, totali) => {
  const metoda = zgjidhMePeshe([
    { value: 'kesh', weight: 45 },
    { value: 'karte', weight: 45 },
    { value: 'transferte', weight: 10 },
  ]);
  const kesti = Math.floor(totali / 2);

  if (statusi === 'e_anuluar') return [];
  if (statusi === 'e_papaguar') {
    return numer(0, 1) === 1 ? [[shitjeId, kesti / 100, metoda, siDateOre(koha)]] : [];
  }
  if (totali > 100000 && numer(1, 5) === 1) {
    const kestiDyte = Math.min(koha + numer(1, 14) * NJE_DITE, DITA_FUNDIT + 20 * 3600 * 1000);
    return [
      [shitjeId, kesti / 100, metoda, siDateOre(koha)],
      [shitjeId, (totali - kesti) / 100, metoda, siDateOre(kestiDyte)],
    ];
  }
  return [[shitjeId, totali / 100, metoda, siDateOre(koha)]];
};

const gjeneroShitjet = (punonjesit) => {
  const shitjet = [];
  const artikujt = [];
  const pagesat = [];
  const ditet = ditetMePeshe();
  const kohet = Array.from({ length: NUMRI_SHITJEVE }, () => kohaNeDite(zgjidhMePeshe(ditet)));
  kohet.sort((a, b) => a - b);

  kohet.forEach((koha, indeksi) => {
    const shitjeId = indeksi + 1;
    const degeId = zgjidhMePeshe(deget.map((d, i) => ({ value: i + 1, weight: d.pesha })));
    // Rregulli 5: punonjesi zgjidhet vetem nga dega e shitjes.
    const [punonjesId] = zgjidh(punonjesit.filter((punonjesi) => punonjesi[1] === degeId));
    const klientId = numer(1, NUMRI_KLIENTEVE - KLIENTE_PA_BLERJE);
    const statusi = zgjidhMePeshe([
      { value: 'e_paguar', weight: 90 },
      { value: 'e_papaguar', weight: 6 },
      { value: 'e_anuluar', weight: 4 },
    ]);

    const artikujtShitjes = gjeneroArtikujt(shitjeId, koha);
    shitjet.push([shitjeId, klientId, punonjesId, degeId, siDateOre(koha), statusi]);
    artikujt.push(...artikujtShitjes);
    gjeneroPagesat(shitjeId, koha, statusi, totaliNeCent(artikujtShitjes)).forEach((pagesa) => {
      pagesat.push([pagesat.length + 1, ...pagesa]);
    });
  });

  return { shitjet, artikujt, pagesat };
};

// Rregulli 7: dega e mberritjes zgjidhet pa degen e nisjes.
const gjeneroTransferimet = (punonjesit) => {
  const degetId = deget.map((_, indeksi) => indeksi + 1);
  const kohet = Array.from({ length: NUMRI_TRANSFERIMEVE }, () =>
    kohaNeDite(ditaMes(DITA_PARE, DITA_FUNDIT)),
  );
  kohet.sort((a, b) => a - b);

  return kohet.map((koha, indeksi) => {
    const degaNga = zgjidh(degetId);
    const degaNe = zgjidh(degetId.filter((id) => id !== degaNga));
    const [punonjesId] = zgjidh(punonjesit.filter((punonjesi) => punonjesi[1] === degaNga));
    return [
      indeksi + 1,
      degaNga,
      degaNe,
      numer(1, produktet.length),
      punonjesId,
      numer(1, 10),
      siDateOre(koha),
    ];
  });
};

const gjeneroTeDhenat = () => {
  const punonjesit = gjeneroPunonjesit();
  const { shitjet, artikujt, pagesat } = gjeneroShitjet(punonjesit);

  // Rendi ka rendesi: tabela prind para tabeles femije.
  return [
    [
      'deget',
      'dege_id, emri, qyteti, adresa, telefoni',
      deget.map((d, i) => [i + 1, d.emri, d.qyteti, d.adresa, `+383 38 000 00${i + 1}`]),
    ],
    [
      'punonjesit',
      'punonjes_id, dege_id, emri, mbiemri, roli, email, paga, data_punesimit',
      punonjesit,
    ],
    [
      'klientet',
      'klient_id, emri, mbiemri, email, telefoni, qyteti, data_regjistrimit',
      gjeneroKlientet(),
    ],
    ['kategorite', 'kategori_id, emri', kategorite.map((emri, i) => [i + 1, emri])],
    [
      'produktet',
      'produkt_id, kategori_id, emri, sku, cmimi, garancia_muaj, aktiv',
      produktet.map((p, i) => [
        i + 1,
        kategorite.indexOf(p.kategoria) + 1,
        p.emri,
        p.sku,
        p.cmimi,
        p.garancia,
        p.aktiv,
      ]),
    ],
    [
      'furnitoret',
      'furnitor_id, emri, email, shteti',
      furnitoret.map((f, i) => [i + 1, f.emri, f.email, f.shteti]),
    ],
    [
      'produkt_furnitor',
      'produkt_id, furnitor_id, cmimi_blerjes, afati_dites',
      gjeneroProduktFurnitor(),
    ],
    ['stoku', 'dege_id, produkt_id, sasia, sasia_minimale', gjeneroStokun()],
    ['shitjet', 'shitje_id, klient_id, punonjes_id, dege_id, data_shitjes, statusi', shitjet],
    ['artikujt_shitjes', 'shitje_id, produkt_id, sasia, cmimi_njesi, zbritja', artikujt],
    ['pagesat', 'pagese_id, shitje_id, shuma, metoda, data_pageses', pagesat],
    [
      'transferimet',
      'transferim_id, dega_nga_id, dega_ne_id, produkt_id, punonjes_id, sasia, data_transferimit',
      gjeneroTransferimet(punonjesit),
    ],
  ];
};

// ---------------------------------------------------------------------------
// Ngarkimi
// ---------------------------------------------------------------------------

const ngarkoTabelen = async (lidhja, tabela, kolonat, rreshtat) => {
  for (let i = 0; i < rreshtat.length; i += MADHESIA_GRUPIT) {
    await lidhja.query(`INSERT INTO ${tabela} (${kolonat}) VALUES ?`, [
      rreshtat.slice(i, i + MADHESIA_GRUPIT),
    ]);
  }
  console.log(`  ${tabela.padEnd(18)}${String(rreshtat.length).padStart(6)}`);
};

const ekzekuto = async () => {
  const lidhja = await mysql.createConnection({
    host: process.env.DB_HOST || '127.0.0.1',
    port: Number(process.env.DB_PORT) || 3306,
    user: process.env.SEED_DB_USER || 'root',
    password: process.env.SEED_DB_PASSWORD || '',
    database: process.env.DB_NAME || 'dyqani_oltp',
  });

  try {
    const teDhenat = gjeneroTeDhenat();
    // Nje transaksion i vetem: ose ngarkohet gjithcka, ose mbeten te dhenat e vjetra.
    await lidhja.beginTransaction();
    for (const [tabela] of [...teDhenat].reverse()) {
      await lidhja.query(`DELETE FROM ${tabela}`);
    }
    console.log('Rreshtat e ngarkuar:');
    for (const [tabela, kolonat, rreshtat] of teDhenat) {
      await ngarkoTabelen(lidhja, tabela, kolonat, rreshtat);
    }
    await lidhja.commit();
    console.log('Seed perfundoi me sukses.');
  } catch (gabimi) {
    await lidhja.rollback();
    throw gabimi;
  } finally {
    await lidhja.end();
  }
};

try {
  await ekzekuto();
} catch (gabimi) {
  console.error(`Seed deshtoi: ${gabimi.code ?? ''} ${gabimi.message}`);
  if (gabimi.code === 'ECONNREFUSED') console.error('Ndizni MySQL ne XAMPP Control Panel.');
  if (gabimi.code === 'ER_BAD_DB_ERROR' || gabimi.code === 'ER_NO_SUCH_TABLE') {
    console.error('Importoni me pare sql/01_schema.sql.');
  }
  process.exitCode = 1;
}