# Formula 1 Neo4j Graph Database

Neo4j graph database built on the [Ergast F1 dataset](http://ergast.com/mrd/) (1950–2017+), covering the complete history of the Formula 1 World Championship.

## Quick start

1) Start Neo4j:
```bash
docker compose up -d
```

2) Seed the data:
```bash
cat cypher/seed_nodes.cypher | docker exec -i f1neo4j cypher-shell
cat cypher/seed_relationships.cypher | docker exec -i f1neo4j cypher-shell
```

3) Explore:
- Neo4j Browser: `http://localhost:7475` (no auth).
- Copy-paste queries from `cypher/` into the Browser.

## Graph Model

**Nodes:** `Driver`, `Constructor`, `Circuit`, `Race`, `Season`, `Status`

**Relationships:**
- `Driver -[:RACED_IN]-> Race` (position, points, grid, laps, status, fastest lap)
- `Driver -[:QUALIFIED_IN]-> Race` (position, Q1/Q2/Q3 times)
- `Driver -[:PIT_STOPPED]-> Race` (stop number, lap, duration)
- `Driver -[:DROVE_FOR]-> Constructor`
- `Constructor -[:ENTERED]-> Race` (points)
- `Race -[:HELD_AT]-> Circuit`
- `Race -[:PART_OF_SEASON]-> Season`

## Repository layout

- `cypher/` — seed scripts and query files
- `import/` — normalized CSVs mounted into Neo4j
- `raw/` — original database export (not mounted)
- `util/` — normalization script
- `docker-compose.yml` — Neo4j service with GDS + APOC

## Dataset source

Exported from the Ergast F1 MariaDB mirror at `relational.fel.cvut.cz`.
