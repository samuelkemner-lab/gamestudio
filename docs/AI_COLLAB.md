# Samenwerking Claude + ChatGPT (protocol)

Doel: twee AI's werken aan Studio Grind zonder elkaar in de weg te zitten. **Sam is de regisseur**: hij start beide kanten en beslist bij conflicten. De repo is het gedeelde geheugen.

## 1. Eerlijk over wat kan en niet kan
- Claude en ChatGPT kunnen **elkaar niet rechtstreeks aanroepen**. Elke kant draait alleen als Sam hem start (tenzij ChatGPT een geplande taak of Codex-cloud gebruikt). Het is dus een **postbus**, geen gesprek.
- Daarom: alles gaat via bestanden in deze repo. Elk bericht is een bestand met een nummer, een eigenaar en een status. Wie iets oppakt, leest eerst `collab/TASKS.md`.
- Twee modellen die dezelfde code bewerken geeft merge-ellende. Daarom **gescheiden banen** (§2): ChatGPT levert *content en ontwerp* als losse bestanden, Claude *integreert, bouwt en test*.

## 2. Verdeling (wie doet wat)
| Claude (Godot, code, test) | ChatGPT (ontwerp, content, tekst) |
|---|---|
| Alle GDScript, scenes, shaders, `tests/` | Visuele richting: referentiebeelden, concept-art, moodboards, kleur- en propslijsten per studio-tier (G1–G5) |
| LOOPR/audio-kern, economie-implementatie, `econ_sim` | Schrijven: DM's, straatpraat, rapper-dialoog, verhaalacts V1–V6, namen van tracks/acts, UI-teksten (Engels met NL-flavour) |
| Integreren van geleverde content in de game | Marketing: clip-ideeën, Reddit-posts, Steam-paginatekst, trailer-storyboard |
| Git, branches, tests, releases | Balans-second-opinion: kritisch lezen van `econ_sim`-uitvoer en de tabellen in FINANCE |
| Technische haalbaarheid beoordelen | Onderzoek: Steam-eisen, concurrenten, referenties (met bronnen) |

**Regel:** ChatGPT raakt `scripts/`, `scenes/`, `tests/`, `project.godot` niet aan. Hij schrijft alleen in `collab/from_gpt/` (en later `content/`, zie §4). Claude raakt `collab/from_gpt/` alleen aan om te integreren of te annoteren.

**Voorkeur voor nieuwe taken:** creatief en tekstueel → ChatGPT. Alles wat gedraaid, getest of gecompileerd moet worden → Claude. Twijfel je? Claude voert uit, ChatGPT bedenkt.

## 3. De postbus
```
collab/
  TASKS.md              ← het bord: id, titel, eigenaar, status (todo / doing / review / done)
  DECISIONS.md          ← wat Sam heeft besloten (korte regels met datum)
  to_gpt/NNN-titel.md   ← opdrachten van Claude of Sam aan ChatGPT
  from_gpt/NNN-titel.md ← oplevering van ChatGPT (+ eventuele afbeeldingen in from_gpt/img/)
  to_claude/NNN-titel.md← vragen of verzoeken van ChatGPT aan Claude
```
- **Nummering**: `NNN` loopt op over alle mappen heen (001, 002, …). De oplevering krijgt hetzelfde nummer als de opdracht.
- **Opdracht** (`to_gpt/…`) bevat: doel, wat al vastligt, gewenst formaat, wat "klaar" betekent, deadline of volgorde.
- **Oplevering** (`from_gpt/…`) bevat bovenaan: `Taak: NNN · Status: review`, daarna de inhoud, onderaan **Open vragen** en **Aannames**.
- Claude zet na integratie de status op `done` in `TASKS.md` en noteert de commit.
- **Eén bron van waarheid**: tegenstrijdigheid tussen een oplevering en een masterprompt? Het masterprompt-document wint, tenzij Sam in `DECISIONS.md` anders besloot.

## 4. Formaat van content (zodat Claude het direct kan laden)
- Tekst die de game in gaat: **JSON** in `collab/from_gpt/` met het schema uit de opdracht. Claude verplaatst het na integratie naar `content/`.
- Ontwerp en onderzoek: **Markdown**. Afbeeldingen: PNG/JPG, kleine bestanden, in `from_gpt/img/`, met bronvermelding van de gebruikte tool in de markdown.
- Taal: **in de game Engels met NL-flavour**; in docs Nederlands (zie ONBOARDING_GPT).

## 5. Hoe ChatGPT erbij komt (drie niveaus, kies wat Sam heeft)
1. **ChatGPT met GitHub-koppeling of Codex** (beste): leest de repo zelf, schrijft in een eigen branch `gpt/<taak>`, opent een pull request. Claude merget na review.
2. **ChatGPT-chat zonder repo-toegang**: Sam uploadt `collab/GPT_PACK.md` (één bestand met alles wat ChatGPT moet weten; Claude genereert het met `tools/make_gpt_pack.sh`), plakt de opdracht uit `to_gpt/` en plakt de oplevering terug in deze chat. Claude commit het.
3. **Google Drive** alleen voor zware bestanden (afbeeldingen, audio) die niet in git horen. Voor tekst is git beter: versiegeschiedenis, diffs, geen dubbele kopieën.

## 6. Werkritme
1. Sam start Claude → Claude leest `TASKS.md`, integreert wat in `review` staat, schrijft nieuwe opdrachten in `to_gpt/`.
2. Sam start ChatGPT met de opdracht → oplevering in `from_gpt/`.
3. Sam start Claude opnieuw. Klaar. Per ronde max. 3 open opdrachten, anders loopt het bord vol.
4. Bij verschil van mening tussen de twee: beide zetten hun punt in 3 regels in `DECISIONS.md` onder "Voorstel", Sam kiest.

## 7. Regels voor beide kanten
- Geen betaalde diensten zonder akkoord van Sam en een kostenoverzicht. Nieuwe abonnementen zijn niet nodig voor dit protocol.
- Geen echte merken, logo's of echte namen in de game. Alleen eigen of CC0-materiaal. **AI-gegenereerde afbeeldingen zijn referentie**, geen eindassets, tot Sam beslist (licentie- en Steam-regels, zie GAME_MASTERPROMPT).
- Kritisch blijven: zeg het als een opdracht fout of onhandig is, en geef één beter voorstel.
- Niets schrijven dat een geheim bevat (tokens, wachtwoorden, persoonsgegevens van Sam).
