# Vodič za odbranu projekta — Formula 1 Neo4j

## Sadržaj

1. [Šta je Neo4j i zašto graf baza?](#1-šta-je-neo4j-i-zašto-graf-baza)
2. [Dataset i zašto je pogodan za grafove](#2-dataset-i-zašto-je-pogodan-za-grafove)
3. [Graf model — čvorovi i relacije](#3-graf-model--čvorovi-i-relacije)
4. [Kako radi import podataka](#4-kako-radi-import-podataka)
5. [Cypher — jezik za upite](#5-cypher--jezik-za-upite)
6. [Prosti upiti — objašnjenje](#6-prosti-upiti--objašnjenje)
7. [Složeni upiti — objašnjenje](#7-složeni-upiti--objašnjenje)
8. [GDS algoritmi — šta rade i zašto](#8-gds-algoritmi--šta-rade-i-zašto)
9. [Kako pokrenuti projekat](#9-kako-pokrenuti-projekat)
10. [Očekivana pitanja profesora](#10-očekivana-pitanja-profesora)

---

## 1. Šta je Neo4j i zašto graf baza?

### Relacione baze vs. graf baze

U relacionim bazama (MySQL, PostgreSQL) podaci se čuvaju u **tabelama** i povezuju se pomoću **JOIN** operacija. Kada imamo mnogo veza između entiteta, JOIN-ovi postaju skupi i kompleksni.

U graf bazama podaci se čuvaju kao **čvorovi** (entiteti) i **relacije** (veze između entiteta). Relacije su "građani prvog reda" — one fizički postoje u bazi kao pointeri, što znači da je praćenje veza operacija konstantne složenosti O(1), za razliku od JOIN-a koji je O(n log n).

### Kada koristiti graf bazu?

- Podaci su prirodno umreženi (socijalne mreže, transportne mreže, sportski rezultati)
- Česti su upiti tipa "nađi sve X povezane sa Y preko Z"
- Dubina veza je bitna (npr. "koji vozači su vozili za isti tim kao vozač koji je vozio sa Hamiltonom")
- Potrebna je analiza strukture mreže (centralnost, zajednice, sličnost)

### Zašto je F1 dataset idealan za graf bazu?

Vozač vozi za konstruktor, takmiči se na trci, trka se održava na stazi, staza je deo sezone... Svaki entitet je prirodno povezan sa više drugih entiteta. U relacionoj bazi bi nam trebalo 5-6 JOIN-ova da dobijemo odgovor tipa "koji vozači su vozili na istoj stazi za isti tim". U Neo4j-u to je jednostavan pattern matching.

---

## 2. Dataset i zašto je pogodan za grafove

### Izvor podataka

**Ergast F1 Database** — najkompletnija javno dostupna baza podataka o Formuli 1, pokriva period od **1950. do 2017+. godine**.

Preuzeta je iz MariaDB baze na `relational.fel.cvut.cz` i eksportovana u CSV format.

### Statistike

| Entitet | Broj zapisa |
|---|---|
| Vozači (Driver) | 840 |
| Trke (Race) | 976 |
| Konstruktori (Constructor) | 208 |
| Staze (Circuit) | 73 |
| Sezone (Season) | 68 |
| Statusi završetka (Status) | 134 |
| Rezultati trka (RACED_IN) | 23,586 |
| Kvalifikacije (QUALIFIED_IN) | 7,397 |
| Pit stopovi (PIT_STOPPED) | 6,070 |
| Vozač-konstruktor veze (DROVE_FOR) | 2,092 |

### Zašto je pogodan za grafove?

1. **Višestruke veze** — Jedan vozač može voziti za više konstruktora, na više trka, na više staza
2. **Bogati atributi na relacijama** — RACED_IN relacija ima poziciju, bodove, vreme, grid poziciju, najbrži krug
3. **Prirodni obrasci** — Timski parovi, rivalstva, transferi između timova, generacije vozača
4. **Dubina istorije** — 70+ godina podataka omogućava analizu evolucije mreže

---

## 3. Graf model — čvorovi i relacije

### Čvorovi (6 tipova)

```
(:Driver)       — Vozač (ime, prezime, datum rođenja, nacionalnost, kod)
(:Constructor)  — Konstruktor/Tim (ime, nacionalnost)
(:Race)         — Trka (ime, godina, runda, datum)
(:Circuit)      — Staza (ime, lokacija, zemlja, koordinate)
(:Season)       — Sezona (godina)
(:Status)       — Status završetka trke (Finished, Retired, Accident, Engine...)
```

### Relacije (7 tipova)

```
(Driver)-[:RACED_IN {position, points, grid, laps, time, fastestLap}]->(Race)
    Vozač je učestvovao u trci. Ovo je NAJVAŽNIJA relacija jer nosi sve rezultate.

(Driver)-[:QUALIFIED_IN {position, q1, q2, q3}]->(Race)
    Rezultati kvalifikacija.

(Driver)-[:PIT_STOPPED {stop, lap, duration, milliseconds}]->(Race)
    Svaki pit stop vozača u trci.

(Driver)-[:DROVE_FOR]->(Constructor)
    Vozač je tokom karijere vozio za ovog konstruktora. Nema duplikata.

(Constructor)-[:ENTERED]->(Race)
    Konstruktor je prijavio bolid na trku.

(Race)-[:HELD_AT]->(Circuit)
    Trka se održala na stazi.

(Race)-[:PART_OF_SEASON]->(Season)
    Trka pripada sezoni.
```

### Zašto ovaj model?

**Odluka:** Rezultati trke su na relaciji `RACED_IN`, a ne kao poseban čvor `Result`.

**Razlog:** U graf bazi, atributi na relacijama su prirodan način da se opišu svojstva interakcije dva entiteta. "Hamilton je završio 1. na Monzi 2023" je svojstvo veze između Hamiltona i te konkretne trke. Da smo napravili čvor `Result`, bismo nepotrebno komplikovali model — svaki upit bi zahtevao jedan hop više.

**Odluka:** `DROVE_FOR` je izdvojena relacija (bez duplikata), iako se ista informacija može izvući iz `RACED_IN`.

**Razlog:** `DROVE_FOR` je denormalizovana relacija koja pojednostavljuje upite tipa "za koga je sve vozio Hamilton?" — umesto da prolazimo kroz svih 23k RACED_IN relacija i ekstrahujemo constructorId, imamo direktnu vezu.

---

## 4. Kako radi import podataka

### Korak 1: Normalizacija (Python)

Skripta `util/normalize_dataset.py` čita sirove CSV fajlove iz `raw/` i pravi Neo4j-friendly CSV-ove u `import/`:

- **Node fajlovi** (`nodes_*.csv`) — jedan red = jedan čvor
- **Relationship fajlovi** (`rels_*.csv`) — jedan red = jedna relacija

Zašto normalizujemo? Sirovi podaci imaju `NULL` stringove, nedostajuće vrednosti, i kolone koje nisu u pravom formatu za Neo4j `LOAD CSV`.

### Korak 2: Constraints (u seed_nodes.cypher)

```cypher
CREATE CONSTRAINT driver_id IF NOT EXISTS
FOR (d:Driver) REQUIRE d.driverId IS UNIQUE;
```

**Šta radi:** Garantuje da ne mogu postojati dva čvora `Driver` sa istim `driverId`. Takođe kreira indeks koji ubrzava `MATCH` i `MERGE` operacije.

**Zašto pre importa:** Bez indeksa, svaki `MERGE` mora da skenira sve čvorove da proveri da li već postoji — sa indeksom to je O(log n).

### Korak 3: LOAD CSV za čvorove

```cypher
CALL {
  LOAD CSV WITH HEADERS FROM 'file:///nodes_drivers.csv' AS row
  WITH row
  WHERE row.`driverId:ID(Driver-ID)` IS NOT NULL
  MERGE (d:Driver {driverId: toInteger(row.`driverId:ID(Driver-ID)`)})
  SET d.name = row.name,
      d.dob  = CASE WHEN row.dob <> '' THEN date(row.dob) ELSE null END
} IN TRANSACTIONS OF 500 ROWS;
```

Ključne stvari:
- **`LOAD CSV WITH HEADERS`** — čita CSV i svaki red pretvara u mapu (key-value)
- **`MERGE`** — ako čvor postoji, nađi ga; ako ne, kreiraj ga (idempotentno)
- **`SET`** — postavi atribute
- **`CASE WHEN`** — rukovanje praznim vrednostima
- **`IN TRANSACTIONS OF 500 ROWS`** — batchuje import u transakcije od 500 redova, sprečava out-of-memory greške na velikim datasetima
- **`WHERE ... IS NOT NULL`** — preskače oštećene redove

### Korak 4: LOAD CSV za relacije

```cypher
MATCH (d:Driver {driverId: toInteger(row.`:START_ID(Driver-ID)`)})
MATCH (r:Race {raceId: toInteger(row.`:END_ID(Race-ID)`)})
MERGE (d)-[rel:RACED_IN {constructorId: ...}]->(r)
```

Prvo pronalazimo oba čvora pomoću `MATCH`, pa tek onda kreiramo relaciju između njih. Zato moraju čvorovi da budu importovani pre relacija.

---

## 5. Cypher — jezik za upite

### Osnovna sintaksa

```
MATCH    — pronađi pattern u grafu (kao SELECT + FROM + JOIN u SQL)
WHERE    — filtriraj rezultate
RETURN   — vrati podatke
ORDER BY — sortiraj
LIMIT    — ograniči broj rezultata
```

### Pattern matching — srce Cypher-a

```cypher
// Čvor
(d:Driver)

// Čvor sa atributom
(d:Driver {name: 'Lewis Hamilton'})

// Relacija između dva čvora
(d:Driver)-[:RACED_IN]->(r:Race)

// Relacija sa atributima
(d:Driver)-[ri:RACED_IN {position: 1}]->(r:Race)

// Lanac od 3 čvora
(d:Driver)-[:RACED_IN]->(r:Race)-[:HELD_AT]->(c:Circuit)
```

### Ključne operacije

| Cypher | SQL ekvivalent | Šta radi |
|---|---|---|
| `MATCH` | `SELECT + JOIN` | Pronalazi pattern |
| `WHERE` | `WHERE` | Filtrira |
| `RETURN` | `SELECT` (kolone) | Bira šta se vraća |
| `WITH` | Podupiti / CTE | Prosleđuje rezultate dalje u pipeline |
| `OPTIONAL MATCH` | `LEFT JOIN` | Pattern koji ne mora da postoji |
| `UNWIND` | `LATERAL JOIN` / unnest | Raspakuje listu u redove |
| `COLLECT()` | `GROUP_CONCAT` / `array_agg` | Skuplja vrednosti u listu |
| `count()` | `COUNT()` | Broji |
| `CALL { }` | Subquery | Podupit sa sopstvenim scope-om |
| `EXISTS { }` | `EXISTS (SELECT...)` | Proverava da li pattern postoji |

---

## 6. Prosti upiti — objašnjenje

### Q01: Osnovni MATCH + RETURN
```cypher
MATCH (d:Driver)
RETURN d.name AS driver, d.nationality AS nationality
LIMIT 10;
```
Najjednostavniji upit. Pronađi sve čvorove tipa Driver, vrati ime i nacionalnost, ograniči na 10.

### Q02: Agregacija (COUNT + GROUP BY)
```cypher
MATCH (d:Driver)
RETURN d.nationality AS nationality, count(*) AS drivers
ORDER BY drivers DESC LIMIT 15;
```
Ekvivalent `SELECT nationality, COUNT(*) FROM drivers GROUP BY nationality`. Cypher automatski grupiše po svim ne-agregiranim kolonama u RETURN.

### Q09: Agregacija nad relacijom
```cypher
MATCH (d:Driver)-[ri:RACED_IN]->(r:Race {year: 2023})
WHERE ri.laps IS NOT NULL AND ri.laps > 0
WITH r, max(ri.laps) AS race_laps
RETURN toInteger(avg(race_laps)) AS avg_laps_per_race;
```
Dvostepena agregacija: prvo nađemo max krugova po trci (WITH), pa onda prosek preko svih trka. `WITH` služi kao "pipeline" — rezultate jednog koraka prosleđuje sledećem.

### Q13: Pattern sa agregatom i filterom (HAVING ekvivalent)
```cypher
MATCH (d:Driver)-[q:QUALIFIED_IN]->(r:Race)
WHERE q.position = 1
WITH d, count(*) AS poles
WHERE poles >= 10
RETURN d.name AS driver, poles ORDER BY poles DESC;
```
`WHERE` posle `WITH` je ekvivalent SQL-ovog `HAVING` — filtrira nakon agregacije.

### Q18: Agregacija + filter (HAVING)
```cypher
MATCH (d:Driver)-[:DROVE_FOR]->(co:Constructor)
WITH d, count(co) AS teams
WHERE teams > 3
RETURN d.name AS driver, teams ORDER BY teams DESC;
```
Pronalazi vozače koji su vozili za više od 3 tima. Praćenje relacije `DROVE_FOR` je O(1) po relaciji.

### Q19: NOT EXISTS — Anti-pattern
```cypher
MATCH (r:Race)
WHERE NOT EXISTS {
  MATCH (d:Driver)-[ri:RACED_IN]->(r)
  WHERE ri.statusId = 1
}
RETURN r.name AS race, r.year AS year;
```
Pronalazi trke gde nijedan vozač nije završio (svi DNF). `EXISTS { }` je subquery koji vraća true/false.

---

## 7. Složeni upiti — objašnjenje

### Q01: CALL subquery — Podijum svake trke
```cypher
MATCH (r:Race {year: 2023})
CALL {
  WITH r
  MATCH (d:Driver)-[ri:RACED_IN]->(r)
  WHERE ri.position <= 3
  MATCH (co:Constructor {constructorId: ri.constructorId})
  RETURN d.name AS driver, co.name AS constructor, ri.position AS position
  ORDER BY ri.position
}
WITH r, collect({driver: driver, constructor: constructor, position: position}) AS podium
RETURN r.name AS race, r.round AS round, podium ORDER BY r.round;
```

**Kako radi:**
1. Spolja: za svaku trku u 2023
2. `CALL { WITH r ... }` — za tu konkretnu trku, nađi top 3 vozača
3. `collect({...})` — skupi rezultate u listu mapa
4. Rezultat: svaka trka sa podijumom kao listom

**Zašto CALL?** Bez CALL subquery-ja, ORDER BY unutar agregirane grupe nije moguć. CALL nam dozvoljava da unutar svake trke sortiramo po poziciji pre nego što collect-ujemo.

### Q04: Poboljšanje od kvalifikacija do trke
```cypher
MATCH (d:Driver)-[q:QUALIFIED_IN]->(r:Race {year: 2023})
MATCH (d)-[ri:RACED_IN]->(r)
WHERE q.position IS NOT NULL AND ri.position IS NOT NULL
WITH d, r, q.position AS quali_pos, ri.position AS race_pos
WITH d, r.name AS race, quali_pos, race_pos, (quali_pos - race_pos) AS gained
WHERE gained > 0
RETURN d.name, race, quali_pos, race_pos, gained
ORDER BY gained DESC LIMIT 15;
```

**Ključno:** Dva MATCH-a na istog vozača i istu trku ali sa različitim relacijama (`QUALIFIED_IN` i `RACED_IN`). Ovo bi u SQL-u bio self-join. U Cypher-u je čitljivije jer pratimo dva puta iz istog čvora.

### Q07: Saigrači — head-to-head
```cypher
MATCH (d1:Driver)-[ri1:RACED_IN]->(r:Race)<-[ri2:RACED_IN]-(d2:Driver)
WHERE ri1.constructorId = ri2.constructorId
  AND d1.driverId < d2.driverId
```

**Pattern:** Dva vozača koji su oba vozili u istoj trci za isti konstruktor. `d1.driverId < d2.driverId` sprečava duplikate (Hamilton vs Bottas = Bottas vs Hamilton).

Ovo je klasičan graf pattern koji je u SQL-u veoma komplikovan (self-join na results tabeli sa GROUP BY).

### Q10: Konstruktori sa 1-2 finišom
```cypher
MATCH (d1:Driver)-[ri1:RACED_IN {position: 1}]->(r:Race)<-[ri2:RACED_IN {position: 2}]-(d2:Driver)
WHERE ri1.constructorId = ri2.constructorId
```

Nalazi trke gde je isti konstruktor imao vozače na 1. i 2. mestu. Pattern matching sa atributima na relaciji — u jednom redu koda izražavamo nešto što bi u SQL-u zahtevalo subquery sa dva JOIN-a.

---

## 8. GDS algoritmi — šta rade i zašto

### Kako GDS radi — 3 koraka

```
1. PROJEKCIJA  → Kreiraj in-memory graf (podskup čvorova i relacija)
2. ALGORITAM   → Pokreni algoritam nad projiciranim grafom
3. ČIŠĆENJE    → Obriši projekciju iz memorije
```

**Zašto projekcija?** GDS algoritmi rade na in-memory grafu koji je optimizovan za računanje. Ne koriste se direktno čvorovi i relacije iz baze — projekcija nam dozvoljava da:
- Uzmemo samo deo grafa koji nas zanima
- Kreiramo "virtuelne" relacije (npr. dva konstruktora su povezana ako dele vozača — ova relacija ne postoji u bazi, ali je kreiramo u projekciji)
- Dodamo težine na veze

### GDS#01: PageRank (Centralnost)

**Šta je PageRank?**
Algoritam koji je Google koristio za rangiranje web stranica. Suština: čvor je "važan" ako na njega pokazuju drugi "važni" čvorovi. Rekurzivna definicija koja se rešava iterativno.

**Kako ga mi koristimo:**
- Čvorovi = Konstruktori
- Veza = Dva konstruktora su povezana ako su delili vozača
- Težina = Broj deljenih vozača

**Projekcija:**
```cypher
MATCH (co1:Constructor)<-[:DROVE_FOR]-(d:Driver)-[:DROVE_FOR]->(co2:Constructor)
WHERE id(co1) < id(co2)
WITH id(co1) AS co1Id, id(co2) AS co2Id, count(DISTINCT d) AS weight
```
Ovo kreira virtuelnu mrežu konstruktora — dva tima su povezana ako je isti vozač vozio za oba, a težina je broj takvih vozača.

**Parametri:**
- `dampingFactor: 0.85` — verovatnoća da "random walker" nastavi da prati veze (standard)
- `maxIterations: 40` — koliko iteracija dok ne konvergira

**Rezultat:** Ferrari (7.99) je najcentralniji jer je kroz njega prošlo najviše vozača koji su vozili i za druge timove.

**Pitanje profesora:** "Zašto ne koristiti samo count vozača po timu?"
**Odgovor:** Broj vozača ne uzima u obzir mrežnu strukturu. Tim sa 50 vozača koji su svi vozili samo za njega bi imao visok count ali nizak PageRank. Ferrari je visok jer njegovi vozači povezuju Ferrari sa MNOGO drugih timova, koji su i sami dobro povezani.

---

### GDS#02: Louvain (Detekcija zajednica)

**Šta je Louvain?**
Algoritam koji pronalazi grupe čvorova (zajednice) koji su gušće povezani međusobno nego sa ostatkom mreže. Optimizuje metriku zvanu **modularnost**.

**Kako ga mi koristimo:**
- Čvorovi = Vozači koji su aktivni 2010+ sa minimum 20 trka
- Veza = Dva vozača su povezana ako su se takmičila u istoj trci
- Težina = Broj zajedničkih trka

**Rezultat:** 3 zajednice:
- **Zajednica A (20):** Hamilton, Vettel, Verstappen... → Hibridna era 2014+
- **Zajednica B (19):** Schumacher, Button, Webber... → 2010-2013 era
- **Zajednica C (5):** Maldonado, Bianchi, Chilton... → Kratke karijere u malim timovima

**Pitanje profesora:** "Zašto ne jednostavno grupisati po godinama?"
**Odgovor:** Louvain ne koristi nikakvu informaciju o godinama — on grupiše isključivo po strukturi grafa. To što je rekonstruisao ere potvrđuje da graf struktura sadrži temporalnu informaciju. Takođe, Louvain hvata nianse: Vettel i Räikkönen su u Zajednici A iako su počeli ranije, jer su vozili dovoljno trka sa novijom generacijom.

---

### GDS#03: Node Similarity (Sličnost)

**Šta je Node Similarity?**
Poredi čvorove na osnovu njihovog susedstva. Ako dva čvora imaju slične susede (mere se Jaccard ili overlap koeficijentom), oni su slični.

**Kako ga mi koristimo:**
- Čvorovi = Staze
- Veza = Dve staze su povezane ako je isti vozač vozio na obe
- Težina = Broj takvih vozača

**Parametri:**
- `similarityCutoff: 0.5` — ignoriši parove sa sličnošću ispod 50%
- `degreeCutoff: 2` — čvor mora imati minimum 2 veze da bude uključen

**Rezultat:** Shanghai i Bahrain (0.892) su najsličniji — obe uvedene 2004, identičan set vozača.

**Pitanje profesora:** "Šta konkretno znači sličnost 0.892?"
**Odgovor:** Koristi se Jaccard koeficijent: `|A ∩ B| / |A ∪ B|`. Ako je 0.892, to znači da 89.2% vozača koji su ikada vozili na bilo kojoj od te dve staze, su vozili na **obe**. Samo 10.8% je vozilo na jednoj ali ne na drugoj.

---

### GDS#04: Weakly Connected Components (Povezanost)

**Šta je WCC?**
Pronalazi grupe čvorova koje su međusobno dostupne — iz svakog čvora u grupi moguće je stići do svakog drugog prateći veze (ignoriše se smer).

**Kako ga mi koristimo:**
- Čvorovi = Konstruktori
- Veza = Dva konstruktora dele vozača

**Rezultat:** 193 od 208 konstruktora (93%) su u jednoj komponenti. 15 timova su izolovani (imali jednog vozača koji nikada nije vozio za drugi tim).

**Pitanje profesora:** "Šta nam ovo govori?"
**Odgovor:** F1 je izuzetno dobro povezana mreža. Kroz lance transfera vozača, praktično svaki tim u 70+ godina istorije može se povezati sa bilo kojim drugim. Ovo pokazuje da je F1 tržište vozača bilo veoma fluidno. Izolovani timovi su uglavnom efemerne ekipe iz ranih 1950-ih koje su učestvovale na samo jednoj trci.

---

### GDS#05: Betweenness Centrality (Centralnost mosta)

**Šta je Betweenness?**
Meri koliko često se čvor nalazi na najkraćem putu između svaka dva druga čvora u mreži. Čvor sa visokim betweenness-om je "most" — ako ga uklonite, delovi mreže postaju slabije povezani.

**Kako ga mi koristimo:**
- Čvorovi = Vozači
- Veza = Dva vozača su povezana ako su vozili za isti konstruktor
- Težina = Broj zajedničkih konstruktora

**Rezultat:** Rodger Ward (36,636), Chris Amon (20,296) sa 14 timova, Stirling Moss (20,096) sa 12 timova.

**Pitanje profesora:** "Zašto Rodger Ward koji nije poznati F1 vozač ima najviši skor?"
**Odgovor:** Ward je bio američki IndyCar vozač. U periodu 1950-1960, Indy 500 je bio deo F1 šampionata. Ward je most između američke trkačke scene (Kurtis Kraft, Kuzma, Watson — timovi koji su isključivo američki) i evropskog F1. Bez njega i sličnih vozača, američki i evropski delovi mreže bi bili nepovezani. Ovo je odličan primer kako betweenness otkriva strukturno važne čvorove koji nisu nužno najpoznatiji.

---

## 9. Kako pokrenuti projekat

```bash
# 1. Startuj Neo4j kontejner
docker compose up -d

# 2. Sačekaj ~30 sekundi da se pokrene, pa importuj podatke
cat cypher/seed_nodes.cypher | docker exec -i f1neo4j cypher-shell
cat cypher/seed_relationships.cypher | docker exec -i f1neo4j cypher-shell

# 3. Otvori Neo4j Browser
# http://localhost:7475
# Connection URL: localhost:7688 (Bolt protokol)

# 4. Copy-paste upite iz cypher/ fajlova u Browser

# 5. Zaustavi
docker compose down

# 6. Potpuni reset (briše podatke)
docker compose down -v
```

### Docker Compose konfiguracija

```yaml
environment:
    - NEO4J_AUTH=none              # Bez lozinke (za lokalni razvoj)
    - NEO4J_PLUGINS=["graph-data-science","apoc"]  # GDS + APOC plugini
```

- **Port 7475** — HTTP (Neo4j Browser web interfejs)
- **Port 7688** — Bolt protokol (za programski pristup i cypher-shell)
- **Volume `./import`** — montiran u kontejner da bi `LOAD CSV` mogao da čita fajlove

---

## 10. Očekivana pitanja profesora

### O modelu

**P: Zašto niste koristili `LapTime` kao poseban čvor?**
O: Imamo 420,000 lap time zapisa. Da smo ih napravili kao čvorove, graf bi bio ogroman bez značajne analitičke koristi. Lap time-ovi su atributi interakcije vozač-trka, ne samostalni entiteti. U Neo4j-u, ako entitet nema sopstvene relacije ka drugim čvorovima, verovatno treba da bude atribut, ne čvor.

**P: Zašto `DROVE_FOR` relacija kad imate `constructorId` na `RACED_IN`?**
O: Denormalizacija. `DROVE_FOR` je sumarizovana relacija koja kaže "Hamilton je u karijeri vozio za McLaren, Mercedes" bez da moramo agregirati 23,000+ RACED_IN relacija. GDS algoritmi koriste ovu relaciju jer je čistija za projekcije.

**P: Zašto `Status` kao poseban čvor?**
O: Postoji 134 različita statusa (Finished, Engine, Accident, Gearbox...). Kao čvor, možemo lako dodati buduće relacije (npr. koje komponente najčešće otkazuju kod kog konstruktora). Kao string atribut, ta fleksibilnost ne postoji.

### O upitima

**P: Koja je razlika između MATCH i OPTIONAL MATCH?**
O: `MATCH` je INNER JOIN — ako pattern ne postoji, red se izbacuje. `OPTIONAL MATCH` je LEFT JOIN — ako pattern ne postoji, atributi su NULL ali red ostaje. Koristimo ga u Q05 complex (DNF razlozi) jer nas zanimaju svi vozači, čak i oni bez DNF-a.

**P: Šta radi WITH?**
O: `WITH` je pipeline operator. Rezultate jednog koraka prosleđuje sledećem. Funkcioniše kao CTE (Common Table Expression) u SQL-u. Takođe služi kao "GROUP BY" — sve što nije u agregacionoj funkciji postaje kolona po kojoj se grupiše.

**P: Zašto MERGE umesto CREATE u importu?**
O: `MERGE` je idempotentno — ako čvor već postoji, ne kreira duplikat. To nam omogućava da pokrenemo import ponovo bez brisanja baze. `CREATE` bi kreirao duplikate.

### O GDS algoritmima

**P: Šta znači `UNWIND [[co1Id, co2Id], [co2Id, co1Id]]` u projekcijama?**
O: Pravi obe "strane" neusmerene veze. GDS očekuje usmerene relacije u projekciji, ali naši algoritmi (PageRank, Louvain, WCC) tretiraju graf kao neusmereni. Zato za svaki par (A, B) kreiramo i relaciju A→B i B→A.

**P: Zašto koristite `gds.graph.project.cypher` umesto `gds.graph.project`?**
O: `gds.graph.project` (native) radi samo sa relacijama koje fizički postoje u bazi. Mi kreiramo virtuelne relacije u projekciji (npr. dva konstruktora su povezana kroz vozača — ova relacija ne postoji u bazi). `project.cypher` nam dozvoljava da koristimo Cypher upit za definisanje čvorova i relacija u projekciji.

**P: Kako tumačite PageRank rezultat za Ferrari?**
O: Ferrari ima skor 7.99, skoro dvostruko više od McLaren-a (4.61). Ovo nije samo zato što je Ferrari imao najviše vozača, već zato što su ti vozači vozili za MNOGO drugih timova koji su i sami centralni. PageRank nagrađuje ne samo direktne veze, već i kvalitet tih veza — veza ka dobro povezanom čvoru vredi više od veze ka izolovnom čvoru.

**P: Može li se Louvain pokrenuti sa drugim parametrima?**
O: Da. Možemo menjati `resolution` parametar — viša rezolucija = više, manjih zajednica; niža = manje, većih. Podrazumevana vrednost je 1.0. Takođe možemo koristiti `includeIntermediateCommunities: true` da vidimo hijerarhijsku strukturu (zajednice unutar zajednica).

**P: Šta bi se desilo da uklonimo `WHERE weight >= 5` iz Louvain projekcije?**
O: Dobili bismo mnogo više šuma. Dva vozača koji su vozili u samo jednoj zajedničkoj trci bi bili povezani. Sa pragom od 5, osiguravamo da su veze značajne — vozači koji su stvarno delili grid u dužem periodu.
