// ═══════════════════════════════════════════════════════════════════════
// GDS#01: PageRank — Centralnost konstruktora na osnovu deljenih vozača
// ═══════════════════════════════════════════════════════════════════════
// Istraživačko pitanje: Koji konstruktori su najuticajniji u F1 mrezi,
// mereno brojem deljenih vozača sa drugim timovima?
// Konstruktori koji dele vise vozača sa razlicitim timovima imaju veci
// PageRank jer su centralniji u "transfernoj" mrezi.

CALL gds.graph.drop('constructorNetwork', false) YIELD graphName
RETURN graphName;

CALL gds.graph.project.cypher(
  'constructorNetwork',
  'MATCH (co:Constructor) RETURN id(co) AS id',
  '
    MATCH (co1:Constructor)<-[:DROVE_FOR]-(d:Driver)-[:DROVE_FOR]->(co2:Constructor)
    WHERE id(co1) < id(co2)
    WITH id(co1) AS co1Id, id(co2) AS co2Id, count(DISTINCT d) AS weight
    UNWIND [[co1Id, co2Id], [co2Id, co1Id]] AS pair
    RETURN pair[0] AS source,
           pair[1] AS target,
           weight AS weight
  ',
  {validateRelationships: false}
);

CALL gds.pageRank.stream('constructorNetwork', {
  relationshipWeightProperty: 'weight',
  dampingFactor: 0.85,
  maxIterations: 40
})
YIELD nodeId, score
RETURN gds.util.asNode(nodeId).name AS constructor,
       round(score, 4) AS influence_score
ORDER BY influence_score DESC
LIMIT 20;

CALL gds.graph.drop('constructorNetwork') YIELD graphName
RETURN graphName;


// ═══════════════════════════════════════════════════════════════════════
// GDS#02: Louvain — Detekcija zajednica vozača na osnovu zajedničkih trka
// ═══════════════════════════════════════════════════════════════════════
// Istraživačko pitanje: Da li se vozači prirodno grupišu u zajednice
// na osnovu toga koliko cesto se takmiče jedni protiv drugih?
// Vozači iz iste ere ce imati jace veze i formirati klastere.

CALL gds.graph.drop('driverCommunities', false) YIELD graphName
RETURN graphName;

CALL gds.graph.project.cypher(
  'driverCommunities',
  '
    MATCH (d:Driver)-[:RACED_IN]->(:Race {year: 2023})
    WITH DISTINCT d
    MATCH (d)-[:RACED_IN]->(r:Race)
    WHERE r.year >= 2018
    RETURN id(d) AS id
  ',
  '
    MATCH (d1:Driver)-[:RACED_IN]->(r:Race)<-[:RACED_IN]-(d2:Driver)
    WHERE r.year >= 2018 AND id(d1) < id(d2)
    WITH id(d1) AS d1Id, id(d2) AS d2Id, count(DISTINCT r) AS weight
    WHERE weight >= 5
    UNWIND [[d1Id, d2Id], [d2Id, d1Id]] AS pair
    RETURN pair[0] AS source,
           pair[1] AS target,
           weight AS weight
  ',
  {validateRelationships: false}
);

CALL gds.louvain.stream('driverCommunities', {
  relationshipWeightProperty: 'weight'
})
YIELD nodeId, communityId
WITH communityId,
     collect(gds.util.asNode(nodeId).name) AS members
RETURN communityId,
       size(members) AS member_count,
       members
ORDER BY member_count DESC
LIMIT 10;

CALL gds.graph.drop('driverCommunities') YIELD graphName
RETURN graphName;


// ═══════════════════════════════════════════════════════════════════════
// GDS#03: Node Similarity — Sličnost staza na osnovu vozača koji su na njima vozili
// ═══════════════════════════════════════════════════════════════════════
// Istraživačko pitanje: Koje staze su najsličnije na osnovu seta vozača
// koji su se na njima takmičili? Slične staze su verovatno iz iste ere
// i imaju sličan "karakter" kalendara.

CALL gds.graph.drop('circuitSimilarity', false) YIELD graphName
RETURN graphName;

CALL gds.graph.project.cypher(
  'circuitSimilarity',
  'MATCH (c:Circuit) RETURN id(c) AS id',
  '
    MATCH (c1:Circuit)<-[:HELD_AT]-(:Race)<-[:RACED_IN]-(d:Driver)-[:RACED_IN]->(:Race)-[:HELD_AT]->(c2:Circuit)
    WHERE id(c1) < id(c2)
    WITH id(c1) AS c1Id, id(c2) AS c2Id, count(DISTINCT d) AS weight
    UNWIND [[c1Id, c2Id], [c2Id, c1Id]] AS pair
    RETURN pair[0] AS source,
           pair[1] AS target,
           weight AS weight
  ',
  {validateRelationships: false}
);

CALL gds.nodeSimilarity.stream('circuitSimilarity', {
  similarityCutoff: 0.5,
  degreeCutoff: 2,
  relationshipWeightProperty: 'weight'
})
YIELD node1, node2, similarity
WITH gds.util.asNode(node1) AS circuit1,
     gds.util.asNode(node2) AS circuit2,
     similarity
RETURN circuit1.name AS circuit_one,
       circuit1.country AS country_one,
       circuit2.name AS circuit_two,
       circuit2.country AS country_two,
       round(similarity, 3) AS similarity
ORDER BY similarity DESC
LIMIT 20;

CALL gds.graph.drop('circuitSimilarity') YIELD graphName
RETURN graphName;


// ═══════════════════════════════════════════════════════════════════════
// GDS#04: Weakly Connected Components — Povezanost mreže konstruktora
// ═══════════════════════════════════════════════════════════════════════
// Istraživačko pitanje: Da li su svi konstruktori u F1 istoriji povezani
// kroz zajedničke vozače, ili postoje izolovane grupe timova koje nikad
// nisu delile vozača? WCC otkriva koliko je F1 mreža fragmentisana.

CALL gds.graph.drop('constructorWCC', false) YIELD graphName
RETURN graphName;

CALL gds.graph.project.cypher(
  'constructorWCC',
  'MATCH (co:Constructor) RETURN id(co) AS id',
  '
    MATCH (co1:Constructor)<-[:DROVE_FOR]-(d:Driver)-[:DROVE_FOR]->(co2:Constructor)
    WHERE id(co1) < id(co2)
    WITH id(co1) AS co1Id, id(co2) AS co2Id, count(DISTINCT d) AS weight
    UNWIND [[co1Id, co2Id], [co2Id, co1Id]] AS pair
    RETURN pair[0] AS source,
           pair[1] AS target,
           weight AS weight
  ',
  {validateRelationships: false}
);

CALL gds.wcc.stream('constructorWCC')
YIELD nodeId, componentId
WITH componentId,
     collect(gds.util.asNode(nodeId).name) AS constructors
RETURN componentId,
       size(constructors) AS team_count,
       constructors[0..10] AS sample_teams
ORDER BY team_count DESC;

CALL gds.graph.drop('constructorWCC') YIELD graphName
RETURN graphName;


// ═══════════════════════════════════════════════════════════════════════
// GDS#05: Betweenness Centrality — Vozači-mostovi između konstruktora
// ═══════════════════════════════════════════════════════════════════════
// Istraživačko pitanje: Koji vozači su najvažniji "mostovi" u F1 mrezi?
// Vozač sa visokim betweenness-om je vozio za timove koji inace ne dele
// mnogo vozača — on je jedini link između tih delova mreze.

CALL gds.graph.drop('driverBetweenness', false) YIELD graphName
RETURN graphName;

CALL gds.graph.project.cypher(
  'driverBetweenness',
  'MATCH (d:Driver) WHERE EXISTS { MATCH (d)-[:DROVE_FOR]->() } RETURN id(d) AS id',
  '
    MATCH (d1:Driver)-[:DROVE_FOR]->(co:Constructor)<-[:DROVE_FOR]-(d2:Driver)
    WHERE id(d1) < id(d2)
    WITH id(d1) AS d1Id, id(d2) AS d2Id, count(DISTINCT co) AS weight
    UNWIND [[d1Id, d2Id], [d2Id, d1Id]] AS pair
    RETURN pair[0] AS source,
           pair[1] AS target,
           weight AS weight
  ',
  {validateRelationships: false}
);

CALL gds.betweenness.stream('driverBetweenness')
YIELD nodeId, score
RETURN gds.util.asNode(nodeId).name AS driver,
       round(score, 2) AS betweenness
ORDER BY betweenness DESC
LIMIT 20;

CALL gds.graph.drop('driverBetweenness') YIELD graphName
RETURN graphName;
