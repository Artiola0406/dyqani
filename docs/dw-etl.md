# Data Warehouse dhe ETL

Rinesa Sallahu

## 1. Qëllimi
Data Warehouse (`dyqani_dw`) shërben për analiza: të ardhurat sipas muajit dhe degës, si dhe produktet e kategoritë më të shitura. Është i ndarë nga `dyqani_oltp`, që analizat e rënda të mos e ngadalësojnë punën e përditshme të dyqanit.

## 2. Granulariteti
Një rresht në `fakt_shitjet` = një produkt në një shitje.

Masat: sasia, të ardhurat, zbritja, marzhi.

## 3. Diagrami Star Schema

```
        dim_koha          dim_produkti
             \               /
              \             /
               fakt_shitjet
              /             \
             /               \
        dim_dega          dim_klienti
```

[Foto e diagramit nga databaza: docs/foto/...]

## 4. Dallimi me Snowflake
Në Star Schema çdo dimension është një tabelë e vetme, p.sh. kategoria ruhet brenda `dim_produkti`. Në Snowflake dimensionet normalizohen në disa tabela, p.sh. kategoria bëhet tabelë më vete. Star ka më pak JOIN dhe pyetje më të thjeshta, Snowflake ka më pak përsëritje të të dhënave.

## 5. Hapat e ETL-së dhe pastrimi

Skriptet: `etl/krijo_csv.js` (përgatit CSV-në) dhe `etl/etl.js` (ETL-ja). Ekzekutimi: `node etl/etl.js`.

**Extract**
- Burimi 1: databaza `dyqani_oltp` (shitjet, artikujt, produktet, degët, klientët).
- Burimi 2: `data/cmimet_furnitoreve.csv`, listë sintetike çmimesh e krijuar nga të dhënat e OLTP-së me ndryshime -4% deri +4% dhe me 5 gabime të qëllimshme.

**Transform**
- CSV: hiqen hapësirat, SKU kthehet në shkronja të mëdha, presja dhjetore kthehet në pikë.
- Refuzohen: SKU e panjohur, çmim që mungon, çmim negativ, çmim që nuk është numër, rresht i dyfishtë.
- Kostoja e produktit = mesatarja e çmimeve të vlefshme nga CSV; nëse mungojnë, merret mesatarja nga OLTP.
- Shitjet e anuluara nuk ngarkohen; shitjet e papaguara ngarkohen.
- Të ardhurat = sasia × çmimi pas zbritjes. Marzhi = të ardhurat - (sasia × kostoja).

**Load**
- Së pari dimensionet, pastaj `fakt_shitjet`, brenda një transaksioni.

## 6. Rezultatet

| Burimi | Hyrës | Të ngarkuar | Të refuzuar |
|---|---|---|---|
| OLTP (artikuj) | 5276 | 5069 | 207 (të anuluara) |
| CSV | 119 | 114 | 5 |

| Rreshti i refuzuar nga CSV | Arsyeja |
|---|---|
| `XXX-999;1;25.00` | SKU e panjohur |
| `LAP-001;2;` | çmimi mungon |
| `LAP-002;1;-15.00` | çmimi jo pozitiv |
| `LAP-002;1;abc` | çmimi nuk është numër |
| `LAP-001;6;368.64` | rresht i dyfishtë |

| Totali | OLTP | DW | Përputhet? |
|---|---|---|---|
| Sasia | 8792 | 8792 | Po |
| Të ardhurat | 1466995.45 | 1466995.45 | Po |

![Rezultati i ETL-së](foto/etl-rezultati.png)

## 7. Riekzekutimi pa dublikime
Fakti ka çelës `UNIQUE` mbi shitjen dhe produktin, dhe ETL-ja përdor `ON DUPLICATE KEY UPDATE`: rreshti ekzistues përditësohet, nuk shtohet përsëri.

| | Rreshta në fakt_shitjet |
|---|---|
| Pas ekzekutimit të parë | 5069 |
| Pas ekzekutimit të dytë | 5069 |
