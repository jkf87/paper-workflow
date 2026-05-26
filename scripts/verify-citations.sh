#!/bin/bash
# verify-citations.sh — Cross-check .bib entries vs \cite{} in .tex files
# Usage: verify-citations.sh <work_dir> [bib_file] [tex_files...]
# Returns 0 if all citations resolve, 1 if issues found
set -euo pipefail

WORK_DIR="${1:?Usage: verify-citations.sh <work_dir> [bib_file] [tex_files...]}"
BIB_FILE="${2:-references.bib}"
shift 2 2>/dev/null || true
TEX_FILES=("${@:-main.tex main-ko.tex}")

cd "$WORK_DIR"

BIB_PATH="$BIB_FILE"
[[ -f "$BIB_PATH" ]] || { echo "❌ No bib file: $BIB_PATH"; exit 1; }

# Extract bib keys (macOS compatible)
TMP_BIB=$(mktemp)
sed -n 's/^@[a-zA-Z]*{\([^,]*\),.*/\1/p' "$BIB_PATH" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//' | sort -u > "$TMP_BIB"
BIB_COUNT=$(wc -l < "$TMP_BIB" | tr -d ' ')

echo "📚 BibTeX: $BIB_COUNT entries in $BIB_FILE"
echo ""

HAS_ISSUES=0

for tex_file in "${TEX_FILES[@]}"; do
  [[ -f "$tex_file" ]] || continue

  # Extract cited keys
  TMP_CITED=$(mktemp)
  sed -n 's/.*\\cite[a-z]*{\([^}]*\)}.*/\1/gp' "$tex_file" \
    | tr ',' '\n' \
    | sed 's/^[[:space:]]*//;s/[[:space:]]*$//' \
    | awk 'NF' \
    | sort -u > "$TMP_CITED"

  CITED_COUNT=$(wc -l < "$TMP_CITED" | tr -d ' ')

  # Compare
  TMP_UNDEF=$(mktemp)
  TMP_UNCITED=$(mktemp)
  comm -23 "$TMP_CITED" "$TMP_BIB" > "$TMP_UNDEF"
  comm -13 "$TMP_CITED" "$TMP_BIB" > "$TMP_UNCITED"

  UNDEF_N=0; UNCITED_N=0
  [[ -s "$TMP_UNDEF" ]]   && UNDEF_N=$(wc -l < "$TMP_UNDEF" | tr -d ' ')
  [[ -s "$TMP_UNCITED" ]] && UNCITED_N=$(wc -l < "$TMP_UNCITED" | tr -d ' ')

  if [[ "$UNDEF_N" -eq 0 && "$UNCITED_N" -eq 0 ]]; then
    echo "✅ $tex_file: $CITED_COUNT citations, all resolved"
  else
    HAS_ISSUES=1
    echo "⚠️  $tex_file: $CITED_COUNT cited, $UNDEF_N undefined, $UNCITED_N uncited"
    if [[ "$UNDEF_N" -gt 0 ]]; then
      echo "   ❌ UNDEFINED (in tex but not in bib):"
      head -20 "$TMP_UNDEF" | while read -r k; do echo "      $k"; done
      [[ "$UNDEF_N" -gt 20 ]] && echo "      ... +$((UNDEF_N - 20)) more"
    fi
    if [[ "$UNCITED_N" -gt 0 ]]; then
      echo "   📌 UNCITED (in bib but not cited):"
      head -20 "$TMP_UNCITED" | while read -r k; do echo "      $k"; done
    fi
  fi

  rm -f "$TMP_CITED" "$TMP_UNDEF" "$TMP_UNCITED"
  echo ""
done

rm -f "$TMP_BIB"

if [[ "$HAS_ISSUES" -eq 0 ]]; then
  echo "🎉 ALL $BIB_COUNT CITATIONS RESOLVED"
else
  echo "⚠️  Issues found — fix before pushing"
fi

exit $HAS_ISSUES
