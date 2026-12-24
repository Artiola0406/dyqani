# Skema: çfarë duhet të dijë ekipi

Skedari: `sql/01_schema.sql`. Importi e fshin databazën `dyqani_oltp` dhe e krijon nga e para. Pas importit ekzekutoni përsëri `node seed/seed.js`.

## Vlerat e lejuara

Shkruajini saktësisht kështu. Çdo vlerë tjetër refuzohet nga CHECK.

| Kolona | Vlerat | DEFAULT |
| --- | --- | --- |
| `punonjesit.roli` | `administrator`, `menaxher`, `shites` | `shites` |
| `shitjet.statusi` | `e_papaguar`, `e_paguar`, `e_anuluar` | `e_papaguar` |
| `pagesat.metoda` | `kesh`, `karte`, `transferte` | `kesh` |
| `artikujt_shitjes.zbritja` | nga 0 deri në 30, në përqindje (10 = 10%) | 0 |

Totali i një artikulli: `sasia * cmimi_njesi * (1 - zbritja / 100)`.

## Kujdes

- **Enisi:** `shitjet.dege_id` duhet të jetë dega e punonjësit, përndryshe trigger-i e refuzon shitjen.
- **Edoniki:** `stoku.sasia` nën zero jep gabimin 4025. Indekset për `data_shitjes` dhe `(dege_id, data_shitjes)` nuk janë në skemë, i shtoni ju te `06_indexes.sql`.
- **Elmedini:** produkti që ka stok, shitje ose transferime nuk fshihet (gabimi 1451, përgjigjja 409). SKU ose email i përsëritur jep gabimin 1062, po ashtu 409. Shkelja e trigger-it jep gabimin 1644.
- **Rinesa:** `zbritja` është përqindje, jo shumë në para.

Ndryshimet në skemë i bën vetëm Artiola.
