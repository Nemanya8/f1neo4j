// Q01: Podijum svake trke u sezoni 2023 (top 3 vozača sa konstruktorima)
MATCH (r:Race {year: 2023})
CALL {
  WITH r
  MATCH (d:Driver)-[ri:RACED_IN]->(r)
  WHERE ri.position IS NOT NULL AND ri.position <= 3
  MATCH (co:Constructor {constructorId: ri.constructorId})
  RETURN d.name AS driver, co.name AS constructor, ri.position AS position
  ORDER BY ri.position ASC
}
WITH r, collect({driver: driver, constructor: constructor, position: position}) AS podium
RETURN r.name AS race, r.round AS round, podium
ORDER BY r.round;

// Q02: Karijerni učinak vozača: pobede, podijumi, bodovi, trke
MATCH (d:Driver)-[ri:RACED_IN]->(r:Race)
WITH d,
     count(ri) AS races,
     sum(ri.points) AS total_points,
     sum(CASE WHEN ri.position = 1 THEN 1 ELSE 0 END) AS wins,
     sum(CASE WHEN ri.position IS NOT NULL AND ri.position <= 3 THEN 1 ELSE 0 END) AS podiums
WHERE races >= 50
RETURN d.name AS driver,
       races,
       wins,
       podiums,
       round(total_points, 1) AS total_points,
       round(toFloat(total_points) / races, 2) AS points_per_race
ORDER BY total_points DESC
LIMIT 20;

// Q03: Evolucija konstruktora: broj bodova po sezoni za top 5 timova
MATCH (co:Constructor)-[:ENTERED]->(r:Race)-[:PART_OF_SEASON]->(s:Season)
WITH co, s.year AS season, sum(co.name) AS _ignore
MATCH (d:Driver)-[ri:RACED_IN]->(r2:Race {year: season})
WHERE ri.constructorId = co.constructorId
WITH co, season, sum(ri.points) AS season_points
WHERE season >= 2019
AND co.name IN ['Mercedes', 'Red Bull', 'Ferrari', 'McLaren', 'Aston Martin']
RETURN co.name AS constructor, season, season_points
ORDER BY co.name, season;

// Q04: Poboljšanje od kvalifikacija do trke: vozači koji su najviše napredovali u 2023
MATCH (d:Driver)-[q:QUALIFIED_IN]->(r:Race {year: 2023})
MATCH (d)-[ri:RACED_IN]->(r)
WHERE q.position IS NOT NULL AND ri.position IS NOT NULL
WITH d, r, q.position AS quali_pos, ri.position AS race_pos
WITH d, r.name AS race, quali_pos, race_pos, (quali_pos - race_pos) AS gained
WHERE gained > 0
RETURN d.name AS driver,
       race,
       quali_pos AS qualified,
       race_pos AS finished,
       gained AS positions_gained
ORDER BY gained DESC
LIMIT 15;

// Q05: Vozači sa najviše odustajanja (DNF) i razlozi
MATCH (d:Driver)-[ri:RACED_IN]->(r:Race)
WHERE ri.statusId <> 1
MATCH (st:Status {statusId: ri.statusId})
WHERE st.status <> 'Finished' AND NOT st.status STARTS WITH '+'
WITH d, st.status AS reason, count(*) AS times
WITH d, collect({reason: reason, count: times}) AS reasons, sum(times) AS total_dnf
WHERE total_dnf >= 30
RETURN d.name AS driver,
       total_dnf,
       reasons[0..5] AS top_reasons
ORDER BY total_dnf DESC
LIMIT 15;

// Q06: Statistika pit stopova po konstruktoru u sezoni 2023 (prosečno vreme)
MATCH (d:Driver)-[ps:PIT_STOPPED]->(r:Race {year: 2023})
MATCH (d)-[ri:RACED_IN]->(r)
MATCH (co:Constructor {constructorId: ri.constructorId})
WHERE ps.milliseconds IS NOT NULL AND ps.milliseconds > 0 AND ps.milliseconds < 60000
WITH co, count(ps) AS total_stops, avg(ps.milliseconds) AS avg_ms
RETURN co.name AS constructor,
       total_stops,
       round(avg_ms / 1000.0, 2) AS avg_pit_stop_seconds
ORDER BY avg_ms ASC;

// Q07: Saigrači koji su vozili zajedno i njihov odnos pobeda
MATCH (d1:Driver)-[ri1:RACED_IN]->(r:Race)<-[ri2:RACED_IN]-(d2:Driver)
WHERE ri1.constructorId = ri2.constructorId
  AND d1.driverId < d2.driverId
  AND ri1.position IS NOT NULL AND ri2.position IS NOT NULL
WITH d1, d2,
     count(r) AS shared_races,
     sum(CASE WHEN ri1.positionOrder < ri2.positionOrder THEN 1 ELSE 0 END) AS d1_ahead,
     sum(CASE WHEN ri2.positionOrder < ri1.positionOrder THEN 1 ELSE 0 END) AS d2_ahead
WHERE shared_races >= 20
RETURN d1.name AS driver_1,
       d2.name AS driver_2,
       shared_races,
       d1_ahead AS driver_1_wins,
       d2_ahead AS driver_2_wins
ORDER BY shared_races DESC
LIMIT 20;

// Q08: Staze na kojima je najčešće dolazilo do odustajanja
MATCH (d:Driver)-[ri:RACED_IN]->(r:Race)-[:HELD_AT]->(c:Circuit)
WITH c, r,
     count(ri) AS starters,
     sum(CASE WHEN ri.statusId <> 1 THEN 1 ELSE 0 END) AS retirements
WITH c,
     count(r) AS total_races,
     sum(starters) AS total_starters,
     sum(retirements) AS total_retirements
RETURN c.name AS circuit,
       c.country AS country,
       total_races,
       total_retirements,
       round(toFloat(total_retirements) * 100 / total_starters, 2) AS retirement_pct
ORDER BY retirement_pct DESC
LIMIT 10;

// Q09: Vozači koji su u istoj trci kvalifikovali i završili na P1 (Grand Slam uslovi)
MATCH (d:Driver)-[q:QUALIFIED_IN]->(r:Race)
WHERE q.position = 1
MATCH (d)-[ri:RACED_IN]->(r)
WHERE ri.position = 1
RETURN d.name AS driver,
       count(r) AS pole_to_win,
       collect(r.name + ' ' + toString(r.year))[0..5] AS example_races
ORDER BY pole_to_win DESC
LIMIT 15;

// Q10: Konstruktori koji su dominirali eru (1-2 finish)
MATCH (r:Race)
CALL {
  WITH r
  MATCH (d1:Driver)-[ri1:RACED_IN {position: 1}]->(r)
  MATCH (d2:Driver)-[ri2:RACED_IN {position: 2}]->(r)
  WHERE ri1.constructorId = ri2.constructorId
  MATCH (co:Constructor {constructorId: ri1.constructorId})
  RETURN co.name AS constructor
  LIMIT 1
}
WITH constructor, count(r) AS one_two_finishes
RETURN constructor, one_two_finishes
ORDER BY one_two_finishes DESC;
