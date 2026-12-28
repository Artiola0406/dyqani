# Të dhënat dhe pyetjet SQL

Të dhënat sintetike, përdoruesit e databazës, VIEW dhe 12 pyetjet. Skedarët: `seed/seed.js`, `seed/katalogu.js`, `sql/03_queries.sql` dhe `sql/04_users.sql`.

## 1. Si ekzekutohet

Në PowerShell, nga folderi `dyqani`, me MySQL të ndezur në XAMPP:

```powershell
& C:\xampp\mysql\bin\mysql.exe -u root -e "source sql/01_schema.sql"
node seed/seed.js
& C:\xampp\mysql\bin\mysql.exe -u root -t -e "source sql/04_users.sql"
& C:\xampp\mysql\bin\mysql.exe -u root -t -e "source sql/03_queries.sql"
```

`01_schema.sql` dhe `seed.js` i fshijnë të dhënat ekzistuese.

## 2. Të dhënat sintetike

| Tabela | Rreshta |
| --- | --- |
| `deget` | 5 |
| `punonjesit` | 20 |
| `klientet` | 200 |
| `kategorite` | 8 |
| `produktet` | 56 |
| `furnitoret` | 8 |
| `produkt_furnitor` | 114 |
| `stoku` | 280 |
| `shitjet` | 1 500 |
| `artikujt_shitjes` | 5 276 |
| `pagesat` | 1 511 |
| `transferimet` | 60 |

- **Periudha:** nga 25 qershori deri më 25 dhjetor 2026, pra gjashtë muaj.
- **Të njëjta te të gjithë:** `faker.seed(20261225)` jep çdo herë të njëjtat të dhëna. Prandaj edhe versioni i librarisë duhet të jetë i njëjtë, `@faker-js/faker` 10.6.0.
- **Një transaksion:** nëse diçka dështon, bëhet ROLLBACK dhe mbeten të dhënat e vjetra.
- **Realizmi:** nëntori dhe dhjetori kanë më shumë shitje, degët kanë madhësi të ndryshme dhe disa produkte shiten më shpesh.
- **Çmimi historik:** deri më 1 shtator produktet nga 300 euro e lart kushtonin 20 euro më shumë. Prandaj `cmimi_njesi` nuk është gjithmonë i barabartë me `produktet.cmimi`.
- **Raste për LEFT JOIN:** 12 klientë pa blerje dhe 3 produkte të pashitura.

`stoku` është gjendja aktuale dhe gjenerohet veçmas. Nuk llogaritet nga shitjet dhe transferimet.

### Rregullat e biznesit në të dhëna

- **Rregulli 5:** punonjësi zgjidhet vetëm nga dega e shitjes, përndryshe trigger-i e refuzon.
- **Rregulli 6:** shitja `e_paguar` ka pagesa sa totali, `e_papaguar` ka më pak ose asnjë, `e_anuluar` nuk ka pagesa.
- **Rregulli 7:** dega e mbërritjes zgjidhet pa degën e nisjes.

## 3. VIEW dhe pyetjet

`v_shitjet_totali` jep një rresht për çdo shitje, me `totali` dhe `paguar`. Pagesat mblidhen me nënpyetje, sepse JOIN njëkohësisht me artikujt dhe pagesat do t'i shumëfishonte shumat.

Të ardhurat llogariten me `statusi <> 'e_anuluar'`. Gjithsej janë 1 466 995,45 euro nga 1 442 shitje.

| Nr. | Pyetja e biznesit | Lloji | Rreshta |
| --- | --- | --- | --- |
| 1 | Cilat produkte aktive kushtojnë mbi 800 euro? | filtrim, renditje | 7 |
| 2 | Cilat janë 10 shitjet e fundit? | INNER JOIN, 4 tabela | 10 |
| 3 | Çfarë duhet furnizuar? | INNER JOIN, 3 tabela | 31 |
| 4 | Cilët klientë nuk kanë blerë asnjëherë? | LEFT JOIN | 12 |
| 5 | Cilat produkte nuk janë shitur asnjëherë? | LEFT JOIN | 3 |
| 6 | Si ecin të ardhurat sipas muajit dhe degës? | GROUP BY, 3 tabela | 35 |
| 7 | Cilët punonjës kanë sjellë mbi 100 000 euro? | GROUP BY, HAVING | 4 |
| 8 | Cilat janë 10 produktet më të shitura? | GROUP BY, LIMIT, 4 tabela | 10 |
| 9 | Sa përqind të të ardhurave sjell çdo kategori? | nënpyetje në SELECT | 8 |
| 10 | Cilat produkte janë më të shtrenjta se mesatarja e kategorisë? | nënpyetje e lidhur | 22 |
| 11 | Cilët klientë shpenzojnë mbi dyfishin e mesatares? | VIEW, nënpyetje në HAVING | 3 |
| 12 | Cilat 10 shitje të papaguara kanë borxhin më të madh? | VIEW, INNER JOIN | 10 |

INSERT, UPDATE dhe DELETE bëhen veçmas mbi një klient prove, që fshihet në fund. Skedari mund të ekzekutohet disa herë.

## 4. Përdoruesit dhe privilegjet

| Përdoruesi | Kush e përdor | Privilegjet te `dyqani_oltp` |
| --- | --- | --- |
| `app_operator` | API-ja | SELECT, INSERT, UPDATE; DELETE vetëm te `produktet` dhe `klientet`; SELECT te `dyqani_dw` |
| `app_lexues` | menaxheri, raportet | vetëm SELECT |

Të dy lidhen vetëm nga `localhost`. Shitjet dhe pagesat nuk fshihen nga aplikacioni: shitja bëhet `e_anuluar`, që të ruhet historia.

Veprimet e refuzuara, të provuara në terminal:

| Përdoruesi | Komanda | Rezultati |
| --- | --- | --- |
| `app_lexues` | UPDATE te `produktet` | gabimi 1142, UPDATE command denied |
| `app_operator` | DELETE te `pagesat` | gabimi 1142, DELETE command denied |
| `app_operator` | DROP TABLE `pagesat` | gabimi 1142, DROP command denied |

`seed.js` lidhet si root, sepse është skript administrimi dhe ekzekutohet para se të krijohen përdoruesit. Aplikacioni nuk lidhet kurrë si root.

Fjalëkalimet te `04_users.sql` janë shembuj për kompjuterin lokal. Vlera e vërtetë shkruhet vetëm te `.env`.

## 5. Pyetje të mundshme në mbrojtje

- **INNER JOIN apo LEFT JOIN?** INNER JOIN kthen vetëm rreshtat me përputhje. LEFT JOIN ruan edhe rreshtat e majtë pa përputhje, prandaj me të gjenden klientët pa blerje.
- **WHERE apo HAVING?** WHERE filtron rreshtat para grupimit, HAVING filtron grupet pas tij. Te pyetja 7, statusi filtrohet me WHERE dhe shuma me HAVING.
- **Pse jo root?** Aplikacioni merr vetëm privilegjet që i duhen. Nëse sulmohet, nuk mund të fshijë tabela.
- **Çka është VIEW?** Një pyetje e ruajtur me emër. Nuk ruan të dhëna, i lexon nga tabelat sa herë thirret.
- **Pse COUNT(DISTINCT shitje_id)?** Pas JOIN me artikujt, një shitje del aq herë sa artikuj ka.
