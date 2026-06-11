#!/usr/bin/env bash
# Tour Elasticsearch (busca) — Aula 10 IFPB — domínio livraria
# Pré-requisito: docker compose --profile search up -d  (ou --profile all)
#                (ES demora ~30-40s; segurança desligada — só para aula)
#
# Índice invertido (termo -> documentos), busca full-text com relevância
# (BM25), tolerância a erro (fuzzy) e agregações (facetas).

set -e
cd "$(dirname "$0")/../.."

ES="http://localhost:9200"

pause() { read -p $'\n  ↵ Enter para continuar...\n' _; }
# imprime o comando e executa via curl (json formatado se houver jq)
req() {
  local method="$1" path="$2" body="${3:-}"
  echo ">  $method $path"
  if [[ -n "$body" ]]; then
    echo "$body" | sed 's/^/     /'
    curl -s -X "$method" "$ES$path" -H 'Content-Type: application/json' -d "$body" | _pp
  else
    curl -s -X "$method" "$ES$path" | _pp
  fi
}
_pp() { if command -v jq >/dev/null 2>&1; then jq .; else cat; echo; fi; }

cat <<'BANNER'

╔══════════════════════════════════════════════════════════════╗
║   ELASTICSEARCH — busca full-text (Aula 10 IFPB)           ║
║   Índice invertido, relevância (BM25), fuzzy e facetas       ║
╚══════════════════════════════════════════════════════════════╝
BANNER

# Confirma que o ES respondeu
echo "Checando o cluster..."
if ! curl -sf "$ES/_cluster/health" >/dev/null; then
  echo "!! Elasticsearch ainda não respondeu em $ES"
  echo "   Espere o healthcheck: docker compose ps  (aguarde 'healthy')."
  exit 1
fi

pause
echo "── [0] apagando índice anterior (se houver) ──"
req DELETE /livros >/dev/null 2>&1 || true
echo "ok"

pause
echo "── [1] indexando livros (cada PUT cria/atualiza um documento) ──"
req PUT /livros/_doc/1 '{"titulo":"O Conde de Monte Cristo","tags":["revolução","vingança"],"nota":4}'
req PUT /livros/_doc/2 '{"titulo":"Introdução ao MongoDB","tags":["nosql","banco"],"nota":4.5}'
req PUT /livros/_doc/3 '{"titulo":"NoSQL Distilled","tags":["nosql","arquitetura"],"nota":4.7}'
req PUT /livros/_doc/4 '{"titulo":"Cassandra: The Definitive Guide","tags":["nosql","wide-column"],"nota":4.2}'
echo "  > aguardando refresh do índice..."
req POST /livros/_refresh >/dev/null; echo "ok"

pause
echo "── [2] busca full-text com RELEVÂNCIA (match + _score) ──"
echo "  'mongo banco' casa 'Introdução ao MongoDB' mesmo sem termo exato:"
req GET '/livros/_search' '{"query":{"match":{"titulo":"mongo banco"}},"_source":["titulo","nota"]}'

pause
echo "── [3] busca TOLERANTE a erro de digitação (fuzzy) ──"
echo "  'casandra' (faltando um s) ainda encontra 'Cassandra':"
req GET '/livros/_search' '{"query":{"match":{"titulo":{"query":"casandra","fuzziness":"AUTO"}}},"_source":["titulo"]}'

pause
echo "── [4] filtro por tag + ordenação por nota ──"
req GET '/livros/_search' '{"query":{"term":{"tags.keyword":"nosql"}},"sort":[{"nota":"desc"}],"_source":["titulo","nota"]}'

pause
echo "── [5] AGREGAÇÃO (faceta): contagem de livros por tag ──"
req GET '/livros/_search' '{"size":0,"aggs":{"por_tag":{"terms":{"field":"tags.keyword"}}}}'

cat <<'FECHO'

──────────────────────────────────────────────────────────────
LIÇÃO: o índice invertido entende "mongo" ≈ "MongoDB" e tolera
"casandra" ≈ "Cassandra", ranqueando por relevância (_score). Um
find()/regex seria rígido e sem ranking. O ES normalmente NÃO é o
source of truth — ele INDEXA dados que vivem no Mongo/SQL para
servir a barra de pesquisa e análises de texto/logs.

Visualize no Kibana: http://localhost:5601
  (Dev Tools console → cole as mesmas queries)
──────────────────────────────────────────────────────────────
FECHO
