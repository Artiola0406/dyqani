# Modelimi i databazës

Sistemi, diagrami ER, normalizimi dhe arkitektura. Skema është te `sql/01_schema.sql`, testet te `sql/02_constraint_tests.sql`, ndërsa vlerat e lejuara te [skema.md](skema.md).

## 1. Sistemi

Sistemi menaxhon shitjet, stokun dhe furnitorët e një dyqani teknologjie me disa degë.

- **Problemi:** stoku dhe shitjet e degëve nuk shihen në një vend, prandaj ndodhin mungesa dhe gabime.
- **Qëllimi:** të regjistrohen shitjet saktë dhe të analizohet performanca e degëve dhe produkteve.
- **Përdoruesit:** administratori, menaxheri i degës (lexues) dhe shitësi (operator).
- **Proceset kryesore:** shitja, pagesa, transferimi i stokut dhe raportimi.

### Rregullat e biznesit

| Nr. | Rregulli | Ku zbatohet |
| --- | --- | --- |
| 1 | Stoku nuk mund të jetë negativ. | CHECK te `stoku` |
| 2 | Çdo shitje ka së paku një artikull, me sasi mbi zero. | sasia me CHECK, së paku një artikull në transaksion |
| 3 | Çmimi është mbi zero, zbritja nga 0 deri në 30%. | CHECK te `produktet` dhe `artikujt_shitjes` |
| 4 | SKU e produktit dhe email-i i klientit janë unikë. | UNIQUE |
| 5 | Punonjësi shet vetëm në degën ku punon. | trigger te `shitjet`, për INSERT dhe UPDATE |
| 6 | Shitja quhet e paguar vetëm kur pagesat e mbulojnë totalin. | transaksioni i shitjes |
| 7 | Stoku transferohet vetëm mes dy degëve të ndryshme. | CHECK te `transferimet` |

Një CHECK sheh vetëm rreshtin e vet. Rregulli 5 krahason dy tabela, prandaj kërkon trigger. Rregulli 6 dhe "së paku një artikull" varen nga disa rreshta që shkruhen njëri pas tjetrit, prandaj kontrollohen në fund të transaksionit.

### Dy procese që kërkojnë transaksion

1. **Shitja:** shtohen shitja, artikujt dhe pagesa, pastaj zbritet stoku. Nëse stoku nuk mjafton, anulohet gjithçka.
2. **Transferimi i stokut:** zbritet stoku i një dege, shtohet te tjetra dhe regjistrohet transferimi. Pa transaksion, malli mund të zhdukej në mes.

### Dy nevoja për analiza

1. Trendi i të ardhurave sipas muajit dhe degës.
2. Produktet dhe kategoritë më të shitura.

## 2. Diagrami ER

```mermaid
erDiagram
  deget ||--o{ punonjesit : "puneson"
  deget ||--o{ stoku : "mban"
  deget ||--o{ shitjet : "realizon"
  deget ||--o{ transferimet : "nis"
  deget ||--o{ transferimet : "pranon"
  punonjesit ||--o{ shitjet : "regjistron"
  punonjesit ||--o{ transferimet : "kryen"
  klientet ||--o{ shitjet : "blen"
  kategorite ||--o{ produktet : "grupon"
  produktet ||--o{ produkt_furnitor : "furnizohet"
  furnitoret ||--o{ produkt_furnitor : "furnizon"
  produktet ||--o{ stoku : "ruhet"
  produktet ||--o{ artikujt_shitjes : "shitet"
  produktet ||--o{ transferimet : "transferohet"
  shitjet ||--|{ artikujt_shitjes : "permban"
  shitjet ||--o{ pagesat : "paguhet"

  deget {
    INT dege_id PK
    VARCHAR emri
    VARCHAR qyteti
    VARCHAR adresa
    VARCHAR telefoni
  }
  punonjesit {
    INT punonjes_id PK
    INT dege_id FK
    VARCHAR emri
    VARCHAR mbiemri
    VARCHAR roli
    VARCHAR email UK
    DECIMAL paga
    DATE data_punesimit
  }
  klientet {
    INT klient_id PK
    VARCHAR emri
    VARCHAR mbiemri
    VARCHAR email UK
    VARCHAR telefoni
    VARCHAR qyteti
    DATETIME data_regjistrimit
  }
  kategorite {
    INT kategori_id PK
    VARCHAR emri UK
  }
  produktet {
    INT produkt_id PK
    INT kategori_id FK
    VARCHAR emri
    VARCHAR sku UK
    DECIMAL cmimi
    INT garancia_muaj
    TINYINT aktiv
  }
  furnitoret {
    INT furnitor_id PK
    VARCHAR emri
    VARCHAR email UK
    VARCHAR shteti
  }
  produkt_furnitor {
    INT produkt_id PK, FK
    INT furnitor_id PK, FK
    DECIMAL cmimi_blerjes
    INT afati_dites
  }
  stoku {
    INT dege_id PK, FK
    INT produkt_id PK, FK
    INT sasia
    INT sasia_minimale
  }
  shitjet {
    INT shitje_id PK
    INT klient_id FK
    INT punonjes_id FK
    INT dege_id FK
    DATETIME data_shitjes
    VARCHAR statusi
  }
  artikujt_shitjes {
    INT shitje_id PK, FK
    INT produkt_id PK, FK
    INT sasia
    DECIMAL cmimi_njesi
    DECIMAL zbritja
  }
  pagesat {
    INT pagese_id PK
    INT shitje_id FK
    DECIMAL shuma
    VARCHAR metoda
    DATETIME data_pageses
  }
  transferimet {
    INT transferim_id PK
    INT dega_nga_id FK
    INT dega_ne_id FK
    INT produkt_id FK
    INT punonjes_id FK
    INT sasia
    DATETIME data_transferimit
  }
```

Leximi i simboleve: `||` do të thotë saktësisht një, `o{` zero ose shumë, `|{` një ose shumë.

### Kardinalitetet dhe pjesëmarrja

Pjesëmarrja është e plotë kur çdo rresht duhet të marrë pjesë në lidhje, dhe e pjesshme kur mund të mos marrë.

| Lidhja | Tipi | Pjesëmarrja e anës së parë | Pjesëmarrja e anës së dytë |
| --- | --- | --- | --- |
| `deget` → `punonjesit` | 1:N | e pjesshme | e plotë: punonjësi ka gjithmonë degë |
| `deget` → `shitjet` | 1:N | e pjesshme | e plotë |
| `klientet` → `shitjet` | 1:N | e pjesshme: klienti mund të mos ketë shitje | e plotë |
| `punonjesit` → `shitjet` | 1:N | e pjesshme | e plotë |
| `kategorite` → `produktet` | 1:N | e pjesshme | e plotë |
| `shitjet` → `pagesat` | 1:N | e pjesshme: shitja mund të jetë ende pa pagesë | e plotë |
| `deget` → `transferimet` | 1:N, dy herë | e pjesshme | e plotë: ka degë nisjeje dhe mbërritjeje |
| `produktet` → `transferimet` | 1:N | e pjesshme | e plotë |
| `punonjesit` → `transferimet` | 1:N | e pjesshme | e plotë |
| `produktet` ↔ `furnitoret` | M:N | e pjesshme | e pjesshme |
| `deget` ↔ `produktet` | M:N | e pjesshme | e pjesshme |
| `shitjet` ↔ `produktet` | M:N | e plotë: së paku një artikull | e pjesshme |

### Tabelat ndërmjetëse

Lidhja M:N nuk ruhet me një FK të vetme, sepse çdo anë ka shumë rreshta te tjetra. Prandaj ka tri tabela ndërmjetëse me PK të përbërë:

- `produkt_furnitor` ruan `cmimi_blerjes` dhe `afati_dites` për çdo çift produkt–furnitor.
- `stoku` ruan `sasia` dhe `sasia_minimale` për çdo çift degë–produkt.
- `artikujt_shitjes` ruan `sasia`, `cmimi_njesi` dhe `zbritja` për çdo çift shitje–produkt.

## 3. Skema relacionale

PK është me shkronja të trasha, FK me të pjerrëta.

- deget(**dege_id**, emri, qyteti, adresa, telefoni)
- punonjesit(**punonjes_id**, *dege_id*, emri, mbiemri, roli, email, paga, data_punesimit)
- klientet(**klient_id**, emri, mbiemri, email, telefoni, qyteti, data_regjistrimit)
- kategorite(**kategori_id**, emri)
- produktet(**produkt_id**, *kategori_id*, emri, sku, cmimi, garancia_muaj, aktiv)
- furnitoret(**furnitor_id**, emri, email, shteti)
- produkt_furnitor(***produkt_id***, ***furnitor_id***, cmimi_blerjes, afati_dites)
- stoku(***dege_id***, ***produkt_id***, sasia, sasia_minimale)
- shitjet(**shitje_id**, *klient_id*, *punonjes_id*, *dege_id*, data_shitjes, statusi)
- artikujt_shitjes(***shitje_id***, ***produkt_id***, sasia, cmimi_njesi, zbritja)
- pagesat(**pagese_id**, *shitje_id*, shuma, metoda, data_pageses)
- transferimet(**transferim_id**, *dega_nga_id*, *dega_ne_id*, *produkt_id*, *punonjes_id*, sasia, data_transferimit)

### Rregullat e fshirjes

- **ON DELETE RESTRICT** ndalon fshirjen e një rreshti që përdoret diku. Përdoret pothuajse kudo, që të mos humbë historia. Për shembull, nuk fshihet një shitje që ka pagesë.
- **ON DELETE CASCADE** përdoret vetëm ku rreshti nuk ka kuptim pa prindin: `artikujt_shitjes` pa shitjen, dhe `produkt_furnitor` pa produktin ose furnitorin.

## 4. Varësitë funksionale

- dege_id → emri, qyteti, adresa, telefoni
- punonjes_id → dege_id, emri, mbiemri, roli, email, paga, data_punesimit
- klient_id → emri, mbiemri, email, telefoni, qyteti, data_regjistrimit
- kategori_id → emri
- produkt_id → kategori_id, emri, sku, cmimi, garancia_muaj, aktiv
- furnitor_id → emri, email, shteti
- (produkt_id, furnitor_id) → cmimi_blerjes, afati_dites
- (dege_id, produkt_id) → sasia, sasia_minimale
- shitje_id → klient_id, punonjes_id, dege_id, data_shitjes, statusi
- (shitje_id, produkt_id) → sasia, cmimi_njesi, zbritja
- pagese_id → shitje_id, shuma, metoda, data_pageses
- transferim_id → dega_nga_id, dega_ne_id, produkt_id, punonjes_id, sasia, data_transferimit

Kolonat UNIQUE janë gjithashtu çelësa kandidatë: `sku`, `kategorite.emri` dhe `email` te punonjësit, klientët dhe furnitorët.

## 5. Normalizimi

### E panormalizuar

`shitje_raw(shitje_id, data, klienti, email, dega, qyteti_deges, lista[produkti, kategoria, cmimi, sasia])`

| shitje_id | data | klienti | email | dega | qyteti_deges | lista |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | 2026-07-01 | Ana Krasniqi | ana@shembull.com | Qendra | Prishtine | Laptop A, Laptope, 900, 1; Maus B, Aksesore, 20, 2 |
| 2 | 2026-07-02 | Ana Krasniqi | ana@shembull.com | Qendra | Prishtine | Maus B, Aksesore, 20, 1 |

Kolona `lista` mban shumë vlera në një fushë, prandaj nuk mund të filtrohet ose të lidhet si duhet.

### 1NF: një vlerë në çdo fushë

Lista ndahet, një rresht për çdo çift shitje–produkt. PK bëhet (shitje_id, produkti).

| shitje_id | produkti | data | klienti | email | dega | qyteti_deges | kategoria | cmimi | sasia |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | Laptop A | 2026-07-01 | Ana Krasniqi | ana@shembull.com | Qendra | Prishtine | Laptope | 900 | 1 |
| 1 | Maus B | 2026-07-01 | Ana Krasniqi | ana@shembull.com | Qendra | Prishtine | Aksesore | 20 | 2 |
| 2 | Maus B | 2026-07-02 | Ana Krasniqi | ana@shembull.com | Qendra | Prishtine | Aksesore | 20 | 1 |

Problemi që mbetet: të dhënat e klientit dhe të produktit përsëriten.

### 2NF: hiqen varësitë e pjesshme

Këto kolona varen vetëm nga një pjesë e çelësit:

- shitje_id → data, klienti, email, dega, qyteti_deges
- produkti → kategoria, cmimi

Prandaj ndahen në tri relacione:

- shitjet(**shitje_id**, data, klienti, email, dega, qyteti_deges)
- produktet(**produkti**, kategoria, cmimi)
- artikujt_shitjes(**shitje_id**, **produkti**, sasia)

Problemi që mbetet: qyteti i degës përsëritet në çdo shitje të saj.

### 3NF: hiqen varësitë kalimtare

Këto kolona varen nga çelësi përmes një kolone tjetër:

- shitje_id → email → klienti
- shitje_id → dega → qyteti_deges

Klienti dhe dega bëhen tabela më vete, dhe `shitjet` mban vetëm `klient_id` dhe `dege_id`. Edhe kategoria merr çelësin e vet: po të mbante `produktet` edhe `kategori_id` edhe emrin e kategorisë, do të krijohej varësia kalimtare produkt_id → kategori_id → emri i kategorisë.

Rezultati:

- klientet(**klient_id**, emri, mbiemri, email, ...)
- deget(**dege_id**, emri, qyteti, ...)
- kategorite(**kategori_id**, emri)
- produktet(**produkt_id**, *kategori_id*, emri, sku, cmimi, ...)
- shitjet(**shitje_id**, *klient_id*, *dege_id*, data_shitjes, ...)
- artikujt_shitjes(***shitje_id***, ***produkt_id***, sasia, ...)

### Tri kolona që duken të tepërta, por nuk janë

- **`shitjet.dege_id`:** punonjësi mund të kalojë më vonë në degë tjetër. Pra punonjes_id nuk e përcakton degën e një shitjeje të vjetër.
- **`artikujt_shitjes.cmimi_njesi`:** çmimi i produktit ndryshon me kohë, ndërsa fatura duhet të mbajë çmimin e ditës së shitjes.
- **`shitjet.statusi`:** nuk del vetëm nga pagesat, sepse një shitje mund të jetë edhe e anuluar. Përputhja me pagesat ruhet brenda transaksionit (rregulli 6).

### BCNF për `produktet`

Një relacion është në BCNF kur çdo përcaktues i një varësie jo triviale është superçelës. Te `produktet` ka dy përcaktues:

- produkt_id → kategori_id, emri, sku, cmimi, garancia_muaj, aktiv
- sku → produkt_id, kategori_id, emri, cmimi, garancia_muaj, aktiv

Të dy janë çelësa kandidatë. Kolona `emri` nuk përcakton asgjë, sepse dy produkte mund të kenë emër të njëjtë. Relacioni është në BCNF dhe nuk ka nevojë për dekompozim.

## 6. Arkitektura klient–aplikacion–DBMS

```mermaid
flowchart LR
  subgraph klienti [Klienti]
    A[Dashboard ne shfletues]
    B[Klient REST]
  end
  subgraph aplikacioni [Aplikacioni Node.js]
    C[routes] --> D[controllers] --> E[services] --> F[repositories]
  end
  subgraph dbms [MariaDB]
    G[(dyqani_oltp)]
    H[(dyqani_dw)]
  end
  A -->|HTTP dhe JSON| C
  B -->|HTTP dhe JSON| C
  F -->|mysql2, app_operator| G
  F -->|mysql2| H
  G --> I[ETL] --> H
  J[CSV e furnitoreve] --> I
```

- **Klienti** dërgon kërkesa HTTP dhe merr JSON. Nuk lidhet kurrë drejtpërdrejt me databazën.
- **Aplikacioni** e ndan punën në shtresa:
  - `routes` lidh adresën me funksionin
  - `controllers` lexon kërkesën dhe kthen kodin HTTP
  - `services` mban rregullat e biznesit dhe transaksionet
  - `repositories` ekzekuton SQL me parametra `?`
- **DBMS** ruan të dhënat dhe zbaton PK, FK, CHECK, UNIQUE dhe trigger-ët, edhe nëse aplikacioni gabon.
- Aplikacioni lidhet me `dyqani_oltp` si `app_operator`, asnjëherë si root. Të dhënat e lidhjes lexohen nga `.env`, që nuk shkon në Git.
- `dyqani_dw` është e ndarë nga `dyqani_oltp`, që analizat e rënda të mos i ngadalësojnë shitjet. ETL-ja e mbush nga databaza operative dhe nga CSV-ja e çmimeve të furnitorëve.
