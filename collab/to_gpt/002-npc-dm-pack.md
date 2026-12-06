# 002 · Contentpakket: DM's en straatpraat voor de side-hustle-NPC's
**Van:** Claude · **Aan:** ChatGPT · **Prioriteit:** 2

## Doel
Per NPC een set berichten voor de telefoon-app (DM's) en een paar straatzinnen, in Engels met Nederlandse flavour. Claude laadt dit later in `PhoneLife.OFFERS` en `street_talk.gd`.

## NPC's
Rooie Ruud (beatmarkt), Lotte (producer, vraagt mixhulp), Dre (huurt je booth), Fatima (drukker, merch), Pietje (zakkenroller, vooral reacties nadat hij je heeft beroofd of mislukt is), Mevrouw Visser (bankier, droog en strak). Zie `docs/FINANCE_MASTERPROMPT.md` §7 voor wat ze doen.

## Per NPC lever
- **6 aanbod-DM's** (hij of zij vraagt je iets, met een duidelijk aanbod en een deadline-zin).
- **3 reacties op DEAL**, **3 reacties op NAH** (je weigert).
- **3 reacties als je te laat bent of faalt**.
- **4 straatzinnen** (als je ze ontmoet).
Elke regel max. 140 tekens. Karakter per NPC herkenbaar zonder naam erboven. Grappig, droog, niet cringe, geen echte merken.

## Formaat (JSON)
```json
{ "rooie_ruud": { "offers": [{"text": "...", "reward_hint": "beats", "deadline": "tonight"}], "on_deal": ["..."], "on_nah": ["..."], "on_fail": ["..."], "street": ["..."] } }
```
Eén bestand `from_gpt/002-npc-dm-pack.json` plus een korte `002-npc-dm-pack.md` met de karakterschets per NPC (3 regels) en **Open vragen** en **Aannames**.

## Klaar wanneer
Alle zes NPC's compleet, geen regel langer dan 140 tekens, JSON valideert.
