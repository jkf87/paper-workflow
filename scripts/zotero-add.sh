#!/bin/bash
# zotero-add.sh — Add a paper to Zotero group and export updated BibTeX
# Usage: zotero-add.sh <group_id> <api_key> <doi_or_arxiv_id> <bib_output_path>
set -euo pipefail

GROUP_ID="${1:?Usage: zotero-add.sh <group_id> <api_key> <doi_or_arxiv_id> <bib_output>}"
API_KEY="${2:?}"
INPUT="${3:?}"
BIB_OUTPUT="${4:-references.bib}"

# Resolve to DOI
if [[ "$INPUT" =~ ^10\. ]]; then
  DOI="$INPUT"
elif [[ "$INPUT" =~ ^[0-9]{4}\.[0-9]+ ]]; then
  # arXiv ID → resolve DOI
  DOI="10.48550/arXiv.${INPUT}"
else
  echo "❌ Cannot parse input as DOI or arXiv ID: $INPUT"
  exit 1
fi

# Verify DOI resolves
echo "🔍 Verifying DOI: $DOI"
HTTP_CODE=$(curl -s -o /dev/null -w "%{http_code}" "https://doi.org/${DOI}")
if [[ "$HTTP_CODE" != "303" && "$HTTP_CODE" != "200" ]]; then
  echo "❌ DOI does not resolve: $DOI (HTTP $HTTP_CODE)"
  exit 1
fi

# Fetch metadata from CrossRef
echo "📥 Fetching metadata from CrossRef..."
META=$(curl -s -H "Accept: application/json" "https://api.crossref.org/works/${DOI}")
if [[ -z "$META" ]]; then
  echo "❌ CrossRef lookup failed for: $DOI"
  exit 1
fi

# Extract fields with python3
ITEM_JSON=$(python3 -c "
import json, sys
data = json.loads('''${META}''')['message']

# Extract authors
creators = []
for a in data.get('author', []):
    creators.append({
        'creatorType': 'author',
        'firstName': a.get('given', ''),
        'lastName': a.get('family', '')
    })

# Determine item type
type_map = {
    'journal-article': 'journalArticle',
    'proceedings-article': 'conferencePaper',
    'book-chapter': 'bookSection',
}
item_type = type_map.get(data.get('type', ''), 'journalArticle')

item = {
    'itemType': item_type,
    'title': data.get('title', [''])[0],
    'creators': creators,
    'DOI': data.get('DOI', ''),
    'date': data.get('published-print', data.get('published-online', data.get('created', {}))).get('date-parts', [['']])[0],
    'url': data.get('URL', ''),
}

# Journal/conference specific
if item_type == 'journalArticle':
    item['publicationTitle'] = data.get('container-title', [''])[0] if data.get('container-title') else ''
    item['volume'] = data.get('volume', '')
    item['issue'] = data.get('issue', '')
    item['pages'] = data.get('page', '')
elif item_type == 'conferencePaper':
    item['proceedingsTitle'] = data.get('container-title', [''])[0] if data.get('container-title') else ''

# Build date string
dp = item.pop('date', [''])
if isinstance(dp, list) and len(dp) >= 3:
    item['date'] = f'{dp[0]}-{dp[1]:02d}-{dp[2]:02d}'
elif isinstance(dp, list) and len(dp) >= 1:
    item['date'] = str(dp[0])

print(json.dumps([item]))
")

echo "📝 Adding to Zotero group $GROUP_ID..."
RESPONSE=$(curl -s -w "\n%{http_code}" \
  -X POST "https://api.zotero.org/groups/${GROUP_ID}/items" \
  -H "Zotero-API-Key: ${API_KEY}" \
  -H "Content-Type: application/json" \
  -d "$ITEM_JSON")

HTTP_CODE=$(echo "$RESPONSE" | tail -1)
BODY=$(echo "$RESPONSE" | sed '$d')

if [[ "$HTTP_CODE" != "200" && "$HTTP_CODE" != "201" ]]; then
  echo "❌ Zotero API error (HTTP $HTTP_CODE):"
  echo "$BODY" | head -20
  exit 1
fi

echo "✅ Added to Zotero"

# Export updated BibTeX
echo "📦 Exporting BibTeX to $BIB_OUTPUT..."
curl -s -H "Zotero-API-Key: ${API_KEY}" \
  "https://api.zotero.org/groups/${GROUP_ID}/items/top?format=bibtex&limit=100" \
  -o "$BIB_OUTPUT"

COUNT=$(grep -c '^@' "$BIB_OUTPUT" 2>/dev/null || echo "0")
echo "✅ BibTeX exported: $COUNT entries → $BIB_OUTPUT"
