// Q01: 10 vozača i njihove nacionalnosti
MATCH (d:Driver)
RETURN d.name AS driver, d.nationality AS nationality
LIMIT 10;

// Q02: Broj vozača po nacionalnosti
MATCH (d:Driver)
RETURN d.nationality AS nationality, count(*) AS drivers
ORDER BY drivers DESC
LIMIT 15;

// Q03: Sve staze u Italiji
MATCH (c:Circuit)
WHERE c.country = 'Italy'
RETURN c.name AS circuit, c.location AS location;

// Q04: Broj trka po sezoni
MATCH (r:Race)-[:PART_OF_SEASON]->(s:Season)
RETURN s.year AS season, count(r) AS races
ORDER BY season DESC;

// Q05: 10 konstruktora sa najviše ulazaka u trke
MATCH (co:Constructor)-[:ENTERED]->(r:Race)
RETURN co.name AS constructor, count(r) AS race_entries
ORDER BY race_entries DESC
LIMIT 10;

// Q06: Svi Grand Prix-evi koji su se održali na stazi Monza
MATCH (r:Race)-[:HELD_AT]->(c:Circuit {name: 'Autodromo Nazionale di Monza'})
RETURN r.name AS race, r.year AS year
ORDER BY year DESC;

// Q07: Broj različitih staza korišćenih po zemlji
MATCH (c:Circuit)
RETURN c.country AS country, count(*) AS circuits
ORDER BY circuits DESC;

// Q08: Vozači koji su vozili za Ferrari
MATCH (d:Driver)-[:DROVE_FOR]->(co:Constructor {name: 'Ferrari'})
RETURN d.name AS driver, d.nationality AS nationality
ORDER BY d.surname;

// Q09: Prosečan broj krugova po trci u 2023. sezoni
MATCH (d:Driver)-[ri:RACED_IN]->(r:Race {year: 2023})
WHERE ri.laps IS NOT NULL AND ri.laps > 0
WITH r, max(ri.laps) AS race_laps
RETURN toInteger(avg(race_laps)) AS avg_laps_per_race;

// Q10: Različiti statusi završetka trke i njihova učestalost
MATCH (st:Status)
OPTIONAL MATCH (d:Driver)-[ri:RACED_IN]->(r:Race)
WHERE ri.statusId = st.statusId
RETURN st.status AS status, count(ri) AS occurrences
ORDER BY occurrences DESC
LIMIT 15;

// Q11: Top 10 vozača po broju ostvarenih pobeda
MATCH (d:Driver)-[ri:RACED_IN]->(r:Race)
WHERE ri.position = 1
RETURN d.name AS driver, count(*) AS wins
ORDER BY wins DESC
LIMIT 10;

// Q12: Staze na kojima se održalo najviše trka
MATCH (r:Race)-[:HELD_AT]->(c:Circuit)
RETURN c.name AS circuit, c.country AS country, count(r) AS races
ORDER BY races DESC
LIMIT 10;

// Q13: Vozači koji su kvalifikacije završili na pole poziciji 10+ puta
MATCH (d:Driver)-[q:QUALIFIED_IN]->(r:Race)
WHERE q.position = 1
WITH d, count(*) AS poles
WHERE poles >= 10
RETURN d.name AS driver, poles
ORDER BY poles DESC;

// Q14: Broj pit stopova po trci u sezoni 2023
MATCH (d:Driver)-[ps:PIT_STOPPED]->(r:Race {year: 2023})
RETURN r.name AS race, count(ps) AS pit_stops
ORDER BY pit_stops DESC;

// Q15: Zemlje sa najviše staza u F1 istoriji
MATCH (c:Circuit)
WITH c.country AS country, count(*) AS circuits
WHERE circuits > 1
RETURN country, circuits
ORDER BY circuits DESC;

// Q16: Konstruktori iz Ujedinjenog Kraljevstva
MATCH (co:Constructor)
WHERE co.nationality = 'British'
RETURN co.name AS constructor
ORDER BY constructor;

// Q17: Najstariji vozači u bazi (po datumu rođenja)
MATCH (d:Driver)
WHERE d.dob IS NOT NULL
RETURN d.name AS driver, d.dob AS born, d.nationality AS nationality
ORDER BY d.dob ASC
LIMIT 10;

// Q18: Vozači koji su vozili za više od 3 konstruktora
MATCH (d:Driver)-[:DROVE_FOR]->(co:Constructor)
WITH d, count(co) AS teams
WHERE teams > 3
RETURN d.name AS driver, teams
ORDER BY teams DESC;

// Q19: Trke na kojima nijedan vozač nije završio sve krugove (svi DNF)
MATCH (r:Race)
WHERE NOT EXISTS {
  MATCH (d:Driver)-[ri:RACED_IN]->(r)
  WHERE ri.statusId = 1
}
RETURN r.name AS race, r.year AS year;

// Q20: Prosečna pozicija na startu (grid) po konstruktoru u 2023
MATCH (d:Driver)-[ri:RACED_IN]->(r:Race {year: 2023})
MATCH (co:Constructor {constructorId: ri.constructorId})
WHERE ri.grid > 0
RETURN co.name AS constructor, round(avg(ri.grid), 2) AS avg_grid
ORDER BY avg_grid ASC;
