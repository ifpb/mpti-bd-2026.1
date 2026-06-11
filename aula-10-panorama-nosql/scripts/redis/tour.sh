#!/usr/bin/env bash
# Tour Redis (chave-valor) — Aula 10 IFPB — domínio livraria
# Pré-requisito: docker compose --profile kv up -d   (ou --profile all)
#
# Estruturas: String+TTL (cache), INCR (contador atômico),
# Hash (documento leve), Sorted Set (ranking), Pub/Sub.

set -e
cd "$(dirname "$0")/../.."

R="docker exec -i aula10-redis redis-cli"

pause() { read -p $'\n  ↵ Enter para continuar...\n' _; }
run()   { echo ">  $*"; eval "$*"; }

cat <<'BANNER'

╔══════════════════════════════════════════════════════════════╗
║   REDIS — chave-valor em memória (Aula 10 IFPB)              ║
║   Cache, contador atômico, hash, ranking e pub/sub           ║
╚══════════════════════════════════════════════════════════════╝
BANNER

pause
echo "── [0] limpando estado anterior ──"
run "$R FLUSHALL"

pause
echo "── [1] CACHE: livro como String + TTL de 60s ──"
run "$R SET livro:1 '{\"titulo\":\"O Conde de Monte Cristo\",\"nota\":4}'"
run "$R EXPIRE livro:1 60"
run "$R GET livro:1"
run "$R TTL livro:1     # segundos restantes até expirar (cache natural)"

pause
echo "── [2] CONTADOR atômico de visualizações (INCR) ──"
run "$R INCR livro:1:views"
run "$R INCR livro:1:views"
run "$R INCR livro:1:views"
run "$R GET livro:1:views   # 3 — sem race condition, é atômico"

pause
echo "── [3] HASH: 'documento' leve para um autor ──"
run "$R HSET autor:dumas nome 'Alexandre Dumas' pais 'França' livros 3"
run "$R HGETALL autor:dumas"
run "$R HINCRBY autor:dumas livros 1   # +1 livro, atômico no campo"
run "$R HGET autor:dumas livros"

pause
echo "── [4] SORTED SET: ranking de livros por nota ──"
run "$R ZADD ranking 4.0 'Monte Cristo'"
run "$R ZADD ranking 4.5 'Introdução ao MongoDB'"
run "$R ZADD ranking 3.8 'Dom Casmurro'"
run "$R ZADD ranking 4.7 'NoSQL Distilled'"
echo "  > top 3 por nota (já ordenado, sem custo de sort na leitura):"
run "$R ZREVRANGE ranking 0 2 WITHSCORES"

pause
echo "── [5] PUB/SUB: mensageria leve (publicação) ──"
echo "  (para ver chegar: em outro terminal rode"
echo "     docker exec -it aula10-redis redis-cli SUBSCRIBE novos-livros )"
run "$R PUBLISH novos-livros 'Novo livro publicado: Cassandra na Prática'"
echo "  > o número retornado = quantos assinantes receberam"

cat <<'FECHO'

──────────────────────────────────────────────────────────────
LIÇÃO: tudo isso é O(1)/O(log n) e em memória. O Sorted Set
resolve "top N por score" sem reordenar a cada leitura — caro
num banco de documentos. Redis = cache, contador, fila, ranking.
Trade-off: é RAM; o dataset precisa caber (ou use eviction).
──────────────────────────────────────────────────────────────
FECHO
