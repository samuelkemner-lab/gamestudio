#!/usr/bin/env bash
# Bundelt alles wat ChatGPT moet weten in één bestand (voor upload in een chat zonder repo-toegang).
# Gebruik: tools/make_gpt_pack.sh   -> schrijft collab/GPT_PACK.md
set -euo pipefail
cd "$(dirname "$0")/.."
OUT=collab/GPT_PACK.md
FILES=(docs/ONBOARDING_GPT.md docs/AI_COLLAB.md collab/TASKS.md collab/DECISIONS.md docs/GAME_MASTERPROMPT.md docs/ART_DIRECTION.md docs/FINANCE_MASTERPROMPT.md docs/STAKES_MASTERPROMPT.md)
{
  echo "# GPT_PACK (gegenereerd $(date +%F)) — alles in één bestand"
  echo "Volgorde: onboarding, protocol, takenbord, besluiten, masterprompts. Open opdrachten staan in collab/to_gpt/ (hieronder meegeleverd)."
  for f in "${FILES[@]}"; do echo; echo "=================== $f ==================="; cat "$f"; done
  for f in collab/to_gpt/*.md; do [ -e "$f" ] && { echo; echo "=================== $f ==================="; cat "$f"; }; done
} > "$OUT"
echo "$OUT: $(wc -c < "$OUT") bytes"
