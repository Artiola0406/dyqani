// Krijon data/cmimet_furnitoreve.csv: nje liste sintetike cmimesh nga furnitoret,
// me disa gabime te qellimshme. Ekzekutohet nga folderi dyqani: node etl/krijo_csv.js
import { mkdir, writeFile } from 'node:fs/promises';
import { lidhu } from './lidhja.js';

const lidhja = await lidhu();
const [rreshtat] = await lidhja.query(`
  SELECT p.sku, pf.furnitor_id, pf.cmimi_blerjes
  FROM dyqani_oltp.produkt_furnitor pf
  JOIN dyqani_oltp.produktet p ON p.produkt_id = pf.produkt_id
  ORDER BY p.produkt_id, pf.furnitor_id`);
await lidhja.end();

// Cmimet ndryshojne pak nga OLTP (-4% deri +4%), si nje liste e re cmimesh.
const linjat = rreshtat.map((r, i) => {
  const cmimi = Number(r.cmimi_blerjes) * (1 + ((i % 9) - 4) / 100);
  return `${r.sku};${r.furnitor_id};${cmimi.toFixed(2)}`;
});

const gabimet = [
  'XXX-999;1;25.00', // SKU qe nuk ekziston
  `${rreshtat[0].sku};2;`, // cmimi mungon
  `${rreshtat[1].sku};1;-15.00`, // cmim negativ
  `${rreshtat[2].sku};1;abc`, // cmimi nuk eshte numer
  linjat[0], // rresht i dyfishte
];

await mkdir('data', { recursive: true });
await writeFile('data/cmimet_furnitoreve.csv', ['sku;furnitor_id;cmimi_blerjes', ...linjat, ...gabimet].join('\n') + '\n');
console.log(`U krijua data/cmimet_furnitoreve.csv me ${linjat.length + gabimet.length} rreshta.`);
