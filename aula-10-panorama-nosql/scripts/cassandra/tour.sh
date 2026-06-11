#!/usr/bin/env bash
# Tour Cassandra (wide-column) — Aula 10 IFPB — domínio livraria
# Pré-requisito: docker compose --profile col up -d   (ou --profile all)
#                (Cassandra demora ~40-60s para ficar healthy)
#
# Tese central: MODELE PELA CONSULTA, não pela entidade.
# A partition key decide onde o dado mora e como é lido. Sem JOIN.

set -e
cd "$(dirname "$0")/../.."

CQL="docker exec -i aula10-cassandra cqlsh"

pause() { read -p $'\n  ↵ Enter para continuar...\n' _; }
run()   { echo ">  cql: $1"; echo "$1" | $CQL; }

cat <<'BANNER'

╔══════════════════════════════════════════════════════════════╗
║   CASSANDRA — wide-column (Aula 10 IFPB)                    ║
║   Modelagem por consulta, partition key e duplicação         ║
╚══════════════════════════════════════════════════════════════╝
BANNER

# Cassandra leva tempo para subir — confirme que está healthy
echo "Checando se o cqlsh responde (Cassandra sobe devagar)..."
if ! echo "describe keyspaces;" | $CQL >/dev/null 2>&1; then
  echo "!! Cassandra ainda não está pronta. Espere o healthcheck:"
  echo "   docker compose ps   (aguarde 'healthy') e rode de novo."
  exit 1
fi

pause
echo "── [0] keyspace da livraria ──"
run "CREATE KEYSPACE IF NOT EXISTS livraria
     WITH replication = {'class':'SimpleStrategy','replication_factor':1};"

pause
echo "── [1] tabela MODELADA PELA CONSULTA: 'resenhas de um livro, recentes 1º' ──"
run "
CREATE TABLE IF NOT EXISTS livraria.resenhas_por_livro (
  livro_id  text,
  criada_em timestamp,
  leitor    text,
  nota      int,
  texto     text,
  PRIMARY KEY (livro_id, criada_em)
) WITH CLUSTERING ORDER BY (criada_em DESC);
"
echo "  livro_id = PARTITION KEY (agrupa e localiza)"
echo "  criada_em = CLUSTERING KEY (ordena dentro da partição)"

pause
echo "── [2] inserindo resenhas ──"
run "INSERT INTO livraria.resenhas_por_livro (livro_id, criada_em, leitor, nota, texto)
     VALUES ('monte-cristo', toTimestamp(now()), 'Ana', 5, 'Sensacional');"
run "INSERT INTO livraria.resenhas_por_livro (livro_id, criada_em, leitor, nota, texto)
     VALUES ('monte-cristo', toTimestamp(now()), 'Bia', 4, 'Muito bom');"
run "INSERT INTO livraria.resenhas_por_livro (livro_id, criada_em, leitor, nota, texto)
     VALUES ('intro-mongo', toTimestamp(now()), 'Caio', 5, 'Didático');"

pause
echo "── [3] consulta EFICIENTE: bate na partition key ──"
run "SELECT leitor, nota, texto FROM livraria.resenhas_por_livro
     WHERE livro_id = 'monte-cristo' LIMIT 10;"

pause
echo "── [4] o que NÃO se faz: consultar por coluna fora da chave ──"
echo "  Esta query é rejeitada (precisaria varrer todas as partições):"
run "SELECT * FROM livraria.resenhas_por_livro WHERE leitor = 'Ana';" || true
echo ""
echo "  > Solução em Cassandra: criar OUTRA tabela com PRIMARY KEY (leitor, ...)."
echo "  > Duplicar dado por padrão de consulta é PROJETO, não erro."

pause
echo "── [5] a 'segunda tabela' para a consulta por leitor ──"
run "
CREATE TABLE IF NOT EXISTS livraria.resenhas_por_leitor (
  leitor    text,
  criada_em timestamp,
  livro_id  text,
  nota      int,
  PRIMARY KEY (leitor, criada_em)
) WITH CLUSTERING ORDER BY (criada_em DESC);
"
run "INSERT INTO livraria.resenhas_por_leitor (leitor, criada_em, livro_id, nota)
     VALUES ('Ana', toTimestamp(now()), 'monte-cristo', 5);"
run "SELECT livro_id, nota FROM livraria.resenhas_por_leitor WHERE leitor = 'Ana';"

cat <<'FECHO'

──────────────────────────────────────────────────────────────
LIÇÃO: Cassandra inverte o paradigma. Você desenha as TABELAS a
partir das CONSULTAS, e duplica dados de propósito (uma tabela por
padrão de acesso). Sem JOIN, sem GROUP BY arbitrário. Em troca:
escrita massiva, alta disponibilidade (AP) e escala linear.
Casos: IoT, telemetria, logs, séries temporais.
──────────────────────────────────────────────────────────────
FECHO
