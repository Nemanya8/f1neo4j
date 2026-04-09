// ── Race -[:HELD_AT]-> Circuit ────────────────────────────────────────

CALL {
  LOAD CSV WITH HEADERS FROM 'file:///rels_race_circuit.csv' AS row
  MATCH (r:Race {raceId: toInteger(row.`:START_ID(Race-ID)`)})
  MATCH (c:Circuit {circuitId: toInteger(row.`:END_ID(Circuit-ID)`)})
  MERGE (r)-[:HELD_AT]->(c)
} IN TRANSACTIONS OF 1000 ROWS;


// ── Race -[:PART_OF_SEASON]-> Season ─────────────────────────────────

CALL {
  LOAD CSV WITH HEADERS FROM 'file:///rels_race_season.csv' AS row
  MATCH (r:Race {raceId: toInteger(row.`:START_ID(Race-ID)`)})
  MATCH (s:Season {year: toInteger(row.`:END_ID(Season-ID)`)})
  MERGE (r)-[:PART_OF_SEASON]->(s)
} IN TRANSACTIONS OF 1000 ROWS;


// ── Driver -[:DROVE_FOR]-> Constructor ───────────────────────────────

CALL {
  LOAD CSV WITH HEADERS FROM 'file:///rels_driver_constructor.csv' AS row
  MATCH (d:Driver {driverId: toInteger(row.`:START_ID(Driver-ID)`)})
  MATCH (co:Constructor {constructorId: toInteger(row.`:END_ID(Constructor-ID)`)})
  MERGE (d)-[:DROVE_FOR]->(co)
} IN TRANSACTIONS OF 1000 ROWS;


// ── Driver -[:RACED_IN]-> Race ───────────────────────────────────────

CALL {
  LOAD CSV WITH HEADERS FROM 'file:///rels_driver_race.csv' AS row
  MATCH (d:Driver {driverId: toInteger(row.`:START_ID(Driver-ID)`)})
  MATCH (r:Race {raceId: toInteger(row.`:END_ID(Race-ID)`)})
  MERGE (d)-[rel:RACED_IN {constructorId: toInteger(row.constructorId)}]->(r)
  SET rel.grid           = CASE WHEN row.`grid:int` <> '' THEN toInteger(row.`grid:int`) ELSE null END,
      rel.position       = CASE WHEN row.position <> '' THEN toInteger(row.position) ELSE null END,
      rel.positionOrder  = CASE WHEN row.`positionOrder:int` <> '' THEN toInteger(row.`positionOrder:int`) ELSE null END,
      rel.points         = CASE WHEN row.`points:float` <> '' THEN toFloat(row.`points:float`) ELSE 0.0 END,
      rel.laps           = CASE WHEN row.`laps:int` <> '' THEN toInteger(row.`laps:int`) ELSE null END,
      rel.time           = CASE WHEN row.time <> '' THEN row.time ELSE null END,
      rel.milliseconds   = CASE WHEN row.milliseconds <> '' THEN toInteger(row.milliseconds) ELSE null END,
      rel.fastestLapTime = CASE WHEN row.fastestLapTime <> '' THEN row.fastestLapTime ELSE null END,
      rel.fastestLapSpeed= CASE WHEN row.fastestLapSpeed <> '' THEN toFloat(row.fastestLapSpeed) ELSE null END,
      rel.rank           = CASE WHEN row.rank <> '' THEN toInteger(row.rank) ELSE null END,
      rel.statusId       = CASE WHEN row.statusId <> '' THEN toInteger(row.statusId) ELSE null END
} IN TRANSACTIONS OF 1000 ROWS;


// ── Driver -[:QUALIFIED_IN]-> Race ───────────────────────────────────

CALL {
  LOAD CSV WITH HEADERS FROM 'file:///rels_driver_qualifying.csv' AS row
  MATCH (d:Driver {driverId: toInteger(row.`:START_ID(Driver-ID)`)})
  MATCH (r:Race {raceId: toInteger(row.`:END_ID(Race-ID)`)})
  MERGE (d)-[rel:QUALIFIED_IN {constructorId: toInteger(row.constructorId)}]->(r)
  SET rel.position = CASE WHEN row.`position:int` <> '' THEN toInteger(row.`position:int`) ELSE null END,
      rel.q1       = CASE WHEN row.q1 <> '' THEN row.q1 ELSE null END,
      rel.q2       = CASE WHEN row.q2 <> '' THEN row.q2 ELSE null END,
      rel.q3       = CASE WHEN row.q3 <> '' THEN row.q3 ELSE null END
} IN TRANSACTIONS OF 1000 ROWS;


// ── Driver -[:PIT_STOPPED]-> Race ────────────────────────────────────

CALL {
  LOAD CSV WITH HEADERS FROM 'file:///rels_driver_pitstop.csv' AS row
  MATCH (d:Driver {driverId: toInteger(row.`:START_ID(Driver-ID)`)})
  MATCH (r:Race {raceId: toInteger(row.`:END_ID(Race-ID)`)})
  CREATE (d)-[rel:PIT_STOPPED]->(r)
  SET rel.stop         = toInteger(row.`stop:int`),
      rel.lap          = toInteger(row.`lap:int`),
      rel.time         = row.time,
      rel.duration     = row.duration,
      rel.milliseconds = toInteger(row.`milliseconds:int`)
} IN TRANSACTIONS OF 1000 ROWS;


// ── Constructor -[:ENTERED]-> Race ───────────────────────────────────

CALL {
  LOAD CSV WITH HEADERS FROM 'file:///rels_constructor_race.csv' AS row
  MATCH (co:Constructor {constructorId: toInteger(row.`:START_ID(Constructor-ID)`)})
  MATCH (r:Race {raceId: toInteger(row.`:END_ID(Race-ID)`)})
  MERGE (co)-[rel:ENTERED]->(r)
  SET rel.points = CASE WHEN row.`points:float` <> '' THEN toFloat(row.`points:float`) ELSE 0.0 END
} IN TRANSACTIONS OF 1000 ROWS;
