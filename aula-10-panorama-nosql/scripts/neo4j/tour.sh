#!/usr/bin/env bash
# Tour Neo4j (grafo) — Aula 10 IFPB — domínio livraria
# Pré-requisito: docker compose --profile graph up -d  (ou --profile all)
#
# Modelo de grafo de propriedades: (Autor)-[:ESCREVEU]->(Livro)<-[:LEU]-(Leitor)
# Mostra Cypher, travessia e recomendação por similaridade de leitura.

set -e
cd "$(dirname "$0")/../.."

# cypher-shell roda dentro do container; auth definido no compose
CY="docker exec -i aula10-neo4j cypher-shell -u neo4j -p livraria123"

pause() { read -p $'\n  ↵ Enter para continuar...\n' _; }
run()   { echo ">  cypher: $1"; echo "$1" | $CY; }

cat <<'BANNER'

╔══════════════════════════════════════════════════════════════╗
║   NEO4J — grafo de propriedades (Aula 10 IFPB)              ║
║   Cypher, travessia e recomendação na livraria               ║
╚══════════════════════════════════════════════════════════════╝
BANNER

pause
echo "── [0] limpando o grafo ──"
run "MATCH (n) DETACH DELETE n;"

pause
echo "── [1] criando nós e relacionamentos (ASCII-art) ──"
run "
CREATE (mc:Livro {titulo:'O Conde de Monte Cristo', ano:2012}),
       (mg:Livro {titulo:'Introdução ao MongoDB', ano:2019}),
       (dc:Livro {titulo:'Dom Casmurro', ano:1899}),
       (dumas:Autor {nome:'Alexandre Dumas'}),
       (assis:Autor {nome:'Machado de Assis'}),
       (ana:Leitor {nome:'Ana'}),
       (bia:Leitor {nome:'Bia'}),
       (caio:Leitor {nome:'Caio'}),
       (dumas)-[:ESCREVEU]->(mc),
       (assis)-[:ESCREVEU]->(dc),
       (ana)-[:LEU {nota:5}]->(mc),
       (ana)-[:LEU {nota:4}]->(dc),
       (bia)-[:LEU {nota:5}]->(mc),
       (bia)-[:LEU {nota:5}]->(mg),
       (caio)-[:LEU {nota:3}]->(dc);
"

pause
echo "── [2] consulta simples: quem escreveu cada livro? ──"
run "MATCH (a:Autor)-[:ESCREVEU]->(l:Livro) RETURN a.nome AS autor, l.titulo AS livro;"

pause
echo "── [3] travessia: o que a Ana leu e quantas estrelas deu ──"
run "MATCH (:Leitor {nome:'Ana'})-[r:LEU]->(l:Livro)
     RETURN l.titulo AS livro, r.nota AS nota ORDER BY nota DESC;"

pause
echo "── [4] RECOMENDAÇÃO: livros lidos por quem leu o mesmo que a Ana ──"
echo "        (e que a Ana ainda NÃO leu) — uma única travessia"
run "
MATCH (ana:Leitor {nome:'Ana'})-[:LEU]->(:Livro)<-[:LEU]-(outro:Leitor)-[:LEU]->(rec:Livro)
WHERE NOT (ana)-[:LEU]->(rec) AND ana <> outro
RETURN rec.titulo AS recomendado, count(*) AS forca
ORDER BY forca DESC;
"

cat <<'FECHO'

──────────────────────────────────────────────────────────────
LIÇÃO: a recomendação acima, no relacional/documento, exigiria
vários JOINs / $lookup aninhados. Em Cypher é UMA travessia
legível. No grafo, o RELACIONAMENTO é o dado — não um join em
tempo de consulta. Casos: recomendação, fraude, redes, N saltos.

Visualize no navegador: http://localhost:7474  (neo4j / livraria123)
  experimente:  MATCH (n)-[r]->(m) RETURN n,r,m
──────────────────────────────────────────────────────────────
FECHO
