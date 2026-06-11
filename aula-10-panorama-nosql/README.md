# Aula 10: Panorama NoSQL — stack poliglota

> **Tese central:** não existe um banco para tudo. Cada **família NoSQL** nasceu
> para um **padrão de acesso** diferente. Esta demo materializa, em scripts
> rodáveis, o **mesmo domínio** (a livraria das aulas 08/09) modelado em quatro
> paradigmas — e mostra *por que* cada um brilha onde brilha.

---

## Stack

| Família | Serviço | Imagem | Container | Porta | UI Web |
|---|---|---|---|---|---|
| **Chave-Valor** | Redis | redis:7-alpine | `aula10-redis` | 6379 | RedisInsight → http://localhost:8001 |
| **Grafo** | Neo4j | neo4j:5-community | `aula10-neo4j` | 7474 / 7687 | Neo4j Browser → http://localhost:7474 |
| **Wide-Column** | Cassandra | cassandra:5.0 | `aula10-cassandra` | 9042 | — (só `cqlsh`) |
| **Busca** | Elasticsearch | elasticsearch:8.15 | `aula10-elasticsearch` | 9200 | Kibana → http://localhost:5601 |

Cada família é um **profile** independente — suba só o que vai demonstrar.

---

## Pré-requisitos

- Docker e Docker Compose (v2)
- Portas livres conforme o profile (6379/8001, 7474/7687, 9042, 9200/5601)
- `jq` é opcional (deixa a saída do Elasticsearch formatada)
- RAM: Redis ~50 MB · Neo4j ~600 MB · Cassandra ~1.5 GB · Elasticsearch+Kibana ~2 GB

> Cassandra e Elasticsearch sobem devagar (~30–60s). Sempre confira
> `docker compose ps` até o estado **healthy** antes de rodar o tour.

---

## Subindo (por profile)

```bash
cd exemplos/aula-10-panorama-nosql

docker compose --profile kv     up -d   # só Redis
docker compose --profile graph  up -d   # só Neo4j
docker compose --profile col    up -d   # só Cassandra
docker compose --profile search up -d   # só Elasticsearch + Kibana
docker compose --profile all    up -d   # tudo

docker compose ps                       # aguarde "healthy"
```

---

## Tours guiados (modo aula)

Cada tour pausa com **Enter** entre os blocos, para discussão:

```bash
bash scripts/redis/tour.sh           # cache, contador, hash, ranking, pub/sub
bash scripts/neo4j/tour.sh           # Cypher, travessia, recomendação
bash scripts/cassandra/tour.sh       # modelagem por consulta, partition key
bash scripts/elasticsearch/tour.sh   # full-text, fuzzy, relevância, facetas
```

CLIs interativos (para explorar à mão):

```bash
docker exec -it aula10-redis      redis-cli
docker exec -it aula10-neo4j      cypher-shell -u neo4j -p livraria123
docker exec -it aula10-cassandra  cqlsh
curl http://localhost:9200/_cat/indices?v        # Elasticsearch
```

---

## O fio condutor — mesmo domínio, 4 modelos

| Banco | Como modela a livraria | Pergunta que responde bem |
|---|---|---|
| **Redis** | livro em cache (TTL), `views` (INCR), ranking (Sorted Set) | "dá o livro X rápido"; "top N por nota" |
| **Neo4j** | `(Autor)-[:ESCREVEU]->(Livro)<-[:LEU]-(Leitor)` | "recomende livros para a Ana" |
| **Cassandra** | `resenhas_por_livro` / `resenhas_por_leitor` | "resenhas do livro X, recentes 1º" |
| **Elasticsearch** | livros indexados (índice invertido) | "ache livros com 'mongo' no título" |

A mesma pergunta muda de dificuldade conforme o banco — é isso que justifica a
**persistência poliglota**: MongoDB como *source of truth*, Redis no cache,
Elasticsearch na busca, e os demais onde o padrão de acesso pede.

---

## Derrubando

```bash
docker compose --profile all down        # para os containers
docker compose --profile all down -v     # + remove volumes (zera os dados)
```

---

## Avisos de segurança (contexto de aula)

Este compose **desliga autenticação/TLS** no Elasticsearch e usa senha fixa no
Neo4j (`livraria123`) **de propósito**, para simplificar a demonstração local.
**Não use esta configuração em produção** nem exponha estas portas na rede.
