#!/usr/bin/env bash
# Tour completo da aula 10 — Panorama NoSQL (modo aula)
# Uso: bash scripts/00-tour-completo.sh
#
# Encadeia os 4 tours por família, na ordem da apresentação, sobre o
# MESMO domínio (livraria). Cada sub-tour pausa com Enter entre os blocos.
#
# Pré-requisito: suba os bancos antes (idealmente todos):
#   docker compose --profile all up -d   &&   docker compose ps  (aguarde healthy)
# Você também pode subir só alguns profiles — os bancos ausentes são PULADOS.

set -e
cd "$(dirname "$0")"

pause() { read -p $'\n  ↵ Enter para o próximo banco...\n' _; }

# roda o tour só se o container existir e estiver rodando
run_if_up() {
  local container="$1" titulo="$2" script="$3"
  echo ""
  echo "══════════════════════════════════════════════════════════════"
  echo "  $titulo"
  echo "══════════════════════════════════════════════════════════════"
  if docker ps --format '{{.Names}}' | grep -q "^${container}$"; then
    bash "$script"
  else
    echo "  ⏭  Container '$container' não está no ar — PULANDO."
    echo "     (suba com o profile correspondente para incluir este banco)"
  fi
}

cat <<'BANNER'

╔══════════════════════════════════════════════════════════════╗
║   PANORAMA NoSQL — Aula 10 IFPB                              ║
║   O MESMO domínio (livraria) em 4 famílias NoSQL             ║
║                                                              ║
║   1. Redis         — chave-valor: cache, contador, ranking   ║
║   2. Neo4j         — grafo: Cypher, travessia, recomendação  ║
║   3. Cassandra     — wide-column: modelagem por consulta     ║
║   4. Elasticsearch — busca: full-text, fuzzy, relevância     ║
║                                                              ║
║   Bancos ausentes (profile não subido) são pulados.          ║
╚══════════════════════════════════════════════════════════════╝
BANNER

run_if_up "aula10-redis"         "[1/4] CHAVE-VALOR — Redis"        "redis/tour.sh"
pause
run_if_up "aula10-neo4j"         "[2/4] GRAFO — Neo4j"              "neo4j/tour.sh"
pause
run_if_up "aula10-cassandra"     "[3/4] WIDE-COLUMN — Cassandra"    "cassandra/tour.sh"
pause
run_if_up "aula10-elasticsearch" "[4/4] BUSCA — Elasticsearch"      "elasticsearch/tour.sh"

cat <<'FECHO'

──────────────────────────────────────────────────────────────
FECHAMENTO: a mesma livraria, quatro modelos. Nenhum é "o
melhor" — cada um respondeu bem a UMA pergunta dominante:
  Redis → "dá rápido pela chave / top N"
  Neo4j → "navegue a relação / recomende"
  Cassandra → "escreva muito, leia pela partição"
  Elasticsearch → "ache por texto com relevância"
Na vida real você COMBINA (persistência poliglota): MongoDB como
source of truth + Redis no cache + Elasticsearch na busca.
──────────────────────────────────────────────────────────────
FECHO
