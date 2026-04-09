# Analiza rezultata GDS algoritama — Formula 1

## Istraživačka pitanja

1. Koji konstruktori su najuticajniji u istoriji F1, posmatrano kroz mrežu transfera vozača?
2. Koji vozači su bili najvažniji "mostovi" između različitih delova F1 mreže?
3. Da li se vozači moderne ere (2010+) prirodno grupišu u generacijske zajednice?
4. Koje staze su najsličnije po sastavu vozača koji su se na njima takmičili?
5. Koliko je F1 mreža konstruktora povezana — postoje li izolovani timovi?

---

## GDS#01: PageRank — Centralnost konstruktora

**Algoritam:** PageRank meri uticaj čvora u mreži. Dva konstruktora su povezana ako su delili vozača, a težina veze je broj deljenih vozača.

**Rezultati:**

| Konstruktor | PageRank |
|---|---|
| Ferrari | 7.9955 |
| Kurtis Kraft | 6.9596 |
| BRM | 6.1748 |
| Maserati | 5.2266 |
| Team Lotus | 4.6440 |
| McLaren | 4.6111 |

**Interpretacija:**

Ferrari dominira sa ubedljivo najvišim PageRank skorom (7.99), što potvrđuje njegovu poziciju kao najcentralnijeg tima u istoriji F1. Ovo nije samo zato što je Ferrari najdugovečniji tim (prisutan od 1950), već zato što je kroz njega prošao ogroman broj vozača koji su takođe vozili za mnoge druge timove — čineći Ferrari čvorištem cele mreže.

Iznenađujuće, Kurtis Kraft (6.96) zauzima drugo mesto. Ovo je artefakt ranih 1950-ih kada je Indy 500 bio deo F1 šampionata — Kurtis Kraft je bio dominantan proizvođač šasija u IndyCar-u, i mnogi američki vozači iz tog perioda su vozili za više različitih ekipa, stvarajući gustu mrežu.

BRM i Maserati na 3. i 4. mestu odražavaju eru 1950-ih i 60-ih kada su vozači slobodno menjali timove iz trke u trku — za razliku od modernog F1 gde su višegodišnji ugovori standard.

McLaren (4.61) je prvi "moderni" gigant na listi, dok Williams (3.72) takođe figurira visoko — oba tima su kroz decenije angažovala veliki broj vozača.

---

## GDS#02: Louvain — Detekcija zajednica vozača (2010+)

**Algoritam:** Louvain detektuje zajednice (klastere) čvorova koji su gušće povezani međusobno nego sa ostatkom mreže. Vozači su povezani brojem zajedničkih trka.

**Rezultati:**

| Zajednica | Veličina | Članovi (primeri) |
|---|---|---|
| A | 20 | Vettel, Alonso, Hamilton, Verstappen, Ricciardo, Bottas, Räikkönen, Sainz, Ocon... |
| B | 19 | Schumacher, Button, Webber, Rosberg, Barrichello, Trulli, Kovalainen, Sutil... |
| C | 5 | Maldonado, Vergne, Pic, Chilton, Bianchi |

**Interpretacija:**

Louvain je otkrio jasnu generacijsku podelu:

**Zajednica A (20 vozača)** — Ovo je "nova garda" F1: vozači koji su definisali eru 2014–2017 (hibridna era). Hamilton, Vettel, Verstappen, Ricciardo, Bottas, Sainz — svi oni su delili grid u ovom periodu. Algoritmom su grupisani jer su vozili jedni protiv drugih u najvećem broju trka.

**Zajednica B (19 vozača)** — Ovo je "stara garda": Schumacher (u svom povratku 2010–2012), Button, Webber, Rosberg, Barrichello. Ovi vozači su dominirali grid 2010–2013, ali su se većinom povukli pre 2015. Ključna razlika od Zajednice A je da su ovi vozači imali više zajedničkih trka jedni sa drugima nego sa vozačima poput Verstappena ili Sainza.

**Zajednica C (5 vozača)** — Najinteresantnija grupa: Maldonado, Vergne, Pic, Chilton i Bianchi. Ovo su vozači koji su imali kratke F1 karijere (2012–2015 period), uglavnom u manjim timovima (Marussia, Caterham, HRT). Algoritam ih je izdvojio jer su oni vozili jedni protiv drugih ali imaju značajno manje zajedničkih trka sa dugogodišnjim vozačima iz Zajednica A i B.

Posebno je dirljivo videti Jules Bianchija u ovoj grupi — podsećanje na tragičan gubitak F1 zajednice 2014.

---

## GDS#03: Node Similarity — Sličnost staza

**Algoritam:** Node Similarity meri koliko su dva čvora slična na osnovu njihovih suseda. Dve staze su sličnije ako se na njima takmičio sličniji set vozača.

**Rezultati:**

| Staza 1 | Staza 2 | Sličnost |
|---|---|---|
| Shanghai | Bahrain | 0.892 |
| Sochi | Red Bull Ring | 0.890 |
| Silverstone | Monaco | 0.872 |
| Jerez | Adelaide | 0.872 |
| Yas Marina | Marina Bay | 0.863 |

**Interpretacija:**

Shanghai i Bahrain (0.892) imaju najvišu sličnost — obe staze su ušle u kalendar 2004. godine i od tada su bile na gotovo svakom F1 kalendaru. To znači da je identičan set modernih vozača vozio na obe staze.

Sochi i Red Bull Ring (0.890) dele sličnu sudbinu — obe su (ponovo) uvedene u kalendar 2014, sredinom hibridne ere.

Silverstone i Monaco (0.872) su klasične staze prisutne od samog početka F1 (1950). Pošto su obe na svakom kalendaru, skoro svaki vozač u istoriji F1 je vozio na obe.

Jerez i Adelaide (0.872) su obe bile aktivne u periodu 1985–1997, pa dele "kasnu turbo/rana V10" generaciju vozača.

Yas Marina i Marina Bay (0.863) — obe su relativno nove staze (2008–2009) i gotovo identičan roster modernih vozača je na njima učestvovao.

Zaključak: sličnost staza direktno odražava period u kom su bile na kalendaru — algoritam je efektivno rekonstruisao "ere" F1 samo na osnovu grafa.

---

## GDS#04: Weakly Connected Components — Povezanost konstruktora

**Algoritam:** WCC pronalazi grupe čvorova koje su međusobno povezane. Ako dva konstruktora dele barem jednog vozača (direktno ili indirektno kroz lanac timova), oni su u istoj komponenti.

**Rezultati:**

| Komponenta | Broj timova | Primeri |
|---|---|---|
| Glavna | 193 | McLaren, Ferrari, Williams, Red Bull, Mercedes, Renault... |
| Izolovane | 15 × 1 | McGuire, Eagle, Stebro, Cisitalia, MBM... |

**Interpretacija:**

Rezultat je izuzetno jasan: **193 od 208 konstruktora (92.8%) su u jednoj povezanoj komponenti.** To znači da se od skoro svakog tima u F1 istoriji može stići do bilo kog drugog tima prateći lanac deljenih vozača.

Na primer: od Red Bulla do Maseratija iz 1950-ih možemo doći kroz lanac: Red Bull → Vettel → Ferrari → Räikkönen → Lotus → Kovalainen → McLaren → Button → Brawn → Barrichello → Jordan → de Cesaris → Brabham → ... → Maserati.

Samo **15 konstruktora je potpuno izolovano** — to su timovi koji su uglavnom učestvovali na samo jednoj trci sa vozačem koji nikada nije vozio za drugi tim. Primeri: McGuire, Cisitalia, Stebro — sve su to efemerne ekipe iz 1950-ih ili 60-ih.

Ovo pokazuje da je F1 izuzetno dobro povezana mreža — transfer vozača između timova tokom 70+ godina istorije je stvorio kompaktan graf bez značajne fragmentacije.

---

## GDS#05: Betweenness Centrality — Vozači-mostovi

**Algoritam:** Betweenness Centrality meri koliko često se čvor nalazi na najkraćem putu između bilo koja dva druga čvora. Vozač sa visokim betweenness-om povezuje delove mreže koji bi inače bili slabije povezani.

**Rezultati:**

| Vozač | Betweenness | Timovi |
|---|---|---|
| Rodger Ward | 36,636 | 7 timova (Kurtis Kraft, Kuzma, Watson...) |
| Troy Ruttman | 32,370 | IndyCar era |
| Chris Amon | 20,296 | 14 timova! |
| Stirling Moss | 20,096 | 12 timova |
| Sebastian Vettel | 12,492 | 4 tima |

**Interpretacija:**

Rodger Ward i Troy Ruttman imaju najviši betweenness jer su bili američki IndyCar vozači koji su učestvovali u Indy 500 dok je on bio deo F1 šampionata (1950–1960). Oni predstavljaju most između američke trkačke scene (Kurtis Kraft, Kuzma, Watson, itd.) i evropskog F1 — bez njih, ova dva dela mreže bi bila mnogo slabije povezana.

Chris Amon (20,296) je vozio za **14 različitih konstruktora** — više nego bilo koji drugi vozač u top 20. Poznat kao "najbrži vozač koji nikada nije pobedio u trci", Amon je povezivao timove iz 1960-ih (Ferrari, Lotus, Cooper) sa timovima iz 1970-ih (Tyrrell, March, Ensign).

Stirling Moss (20,096) je sličan slučaj — legendarni vozač koji je vozio za 12 timova u periodu kada su se vozači slobodno kretali između ekipa.

Najinteresantniji je **Sebastian Vettel (12,492)** sa samo 4 tima (BMW Sauber, Toro Rosso, Red Bull, Ferrari). Uprkos malom broju timova, Vettel ima visok betweenness jer je svaki od tih timova iz potpuno različitog dela mreže — on povezuje "Red Bull familiju" (Toro Rosso/Red Bull) sa Ferrarijem i BMW-om, što su inače slabo povezani klasteri.

---

## Zaključak

Graf analiza F1 podataka otkriva strukturu koja se ne vidi u tabelarnim podacima:

1. **Ferrari je centar F1 univerzuma** — ne samo po trofejima, već po strukturnoj poziciji u mreži transfera.
2. **Generacije vozača formiraju jasne klastere** — Louvain je bez ikakvog datumskog inputa rekonstruisao poznate F1 ere.
3. **F1 je skoro potpuno povezana mreža** — 93% timova je u jednoj komponenti, što govori o fluidnosti tržišta vozača.
4. **Sličnost staza otkriva kalendarske ere** — algoritam je samo na osnovu grafa otkrio koje staze pripadaju istom periodu.
5. **Betweenness otkriva "skrivene" ključne figure** — vozači poput Amona i Warda, koji nisu šampioni, su strukturno najvažniji za povezanost cele mreže.
