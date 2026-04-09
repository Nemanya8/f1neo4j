// ── Constraints ──────────────────────────────────────────────────────

CREATE CONSTRAINT season_year IF NOT EXISTS
FOR (s:Season) REQUIRE s.year IS UNIQUE;

CREATE CONSTRAINT circuit_id IF NOT EXISTS
FOR (c:Circuit) REQUIRE c.circuitId IS UNIQUE;

CREATE CONSTRAINT constructor_id IF NOT EXISTS
FOR (co:Constructor) REQUIRE co.constructorId IS UNIQUE;

CREATE CONSTRAINT driver_id IF NOT EXISTS
FOR (d:Driver) REQUIRE d.driverId IS UNIQUE;

CREATE CONSTRAINT race_id IF NOT EXISTS
FOR (r:Race) REQUIRE r.raceId IS UNIQUE;

CREATE CONSTRAINT status_id IF NOT EXISTS
FOR (st:Status) REQUIRE st.statusId IS UNIQUE;


// ── Season ───────────────────────────────────────────────────────────

CALL {
  LOAD CSV WITH HEADERS FROM 'file:///nodes_seasons.csv' AS row
  WITH row
  WHERE row.`year:ID(Season-ID)` IS NOT NULL
  MERGE (s:Season {year: toInteger(row.`year:ID(Season-ID)`)})
  SET s.url = row.url
} IN TRANSACTIONS OF 500 ROWS;


// ── Circuit ──────────────────────────────────────────────────────────

CALL {
  LOAD CSV WITH HEADERS FROM 'file:///nodes_circuits.csv' AS row
  WITH row
  WHERE row.`circuitId:ID(Circuit-ID)` IS NOT NULL
  MERGE (c:Circuit {circuitId: toInteger(row.`circuitId:ID(Circuit-ID)`)})
  SET c.ref      = row.ref,
      c.name     = row.name,
      c.location = row.location,
      c.country  = row.country,
      c.lat      = toFloat(row.`lat:float`),
      c.lng      = toFloat(row.`lng:float`),
      c.alt      = CASE WHEN row.`alt:int` <> '' THEN toInteger(row.`alt:int`) ELSE null END,
      c.url      = row.url
} IN TRANSACTIONS OF 500 ROWS;


// ── Constructor ──────────────────────────────────────────────────────

CALL {
  LOAD CSV WITH HEADERS FROM 'file:///nodes_constructors.csv' AS row
  WITH row
  WHERE row.`constructorId:ID(Constructor-ID)` IS NOT NULL
  MERGE (co:Constructor {constructorId: toInteger(row.`constructorId:ID(Constructor-ID)`)})
  SET co.ref         = row.ref,
      co.name        = row.name,
      co.nationality = row.nationality,
      co.url         = row.url
} IN TRANSACTIONS OF 500 ROWS;


// ── Driver ───────────────────────────────────────────────────────────

CALL {
  LOAD CSV WITH HEADERS FROM 'file:///nodes_drivers.csv' AS row
  WITH row
  WHERE row.`driverId:ID(Driver-ID)` IS NOT NULL
  MERGE (d:Driver {driverId: toInteger(row.`driverId:ID(Driver-ID)`)})
  SET d.ref         = row.ref,
      d.number      = CASE WHEN row.number <> '' THEN toInteger(row.number) ELSE null END,
      d.code        = CASE WHEN row.code <> '' THEN row.code ELSE null END,
      d.forename    = row.forename,
      d.surname     = row.surname,
      d.name        = row.name,
      d.dob         = CASE WHEN row.dob <> '' THEN date(row.dob) ELSE null END,
      d.nationality = row.nationality,
      d.url         = row.url
} IN TRANSACTIONS OF 500 ROWS;


// ── Race ─────────────────────────────────────────────────────────────

CALL {
  LOAD CSV WITH HEADERS FROM 'file:///nodes_races.csv' AS row
  WITH row
  WHERE row.`raceId:ID(Race-ID)` IS NOT NULL
  MERGE (r:Race {raceId: toInteger(row.`raceId:ID(Race-ID)`)})
  SET r.year  = toInteger(row.`year:int`),
      r.round = toInteger(row.`round:int`),
      r.name  = row.name,
      r.date  = CASE WHEN row.date <> '' THEN date(row.date) ELSE null END,
      r.time  = row.time,
      r.url   = row.url
} IN TRANSACTIONS OF 500 ROWS;


// ── Status ───────────────────────────────────────────────────────────

CALL {
  LOAD CSV WITH HEADERS FROM 'file:///nodes_status.csv' AS row
  WITH row
  WHERE row.`statusId:ID(Status-ID)` IS NOT NULL
  MERGE (st:Status {statusId: toInteger(row.`statusId:ID(Status-ID)`)})
  SET st.status = row.status
} IN TRANSACTIONS OF 500 ROWS;
