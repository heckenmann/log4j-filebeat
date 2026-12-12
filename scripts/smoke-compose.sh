#!/usr/bin/env bash
# Build the demo and check one Log4j event reaches Elasticsearch through Filebeat.
set -euo pipefail

project="log4j-filebeat-smoke-${GITHUB_RUN_ID:-$$}-${GITHUB_RUN_ATTEMPT:-1}"
compose=(docker compose --project-name "$project")
cleanup() {
  local result=$?
  if (( result != 0 )); then
    "${compose[@]}" ps || true
    "${compose[@]}" logs --no-color --tail=80 || true
  fi
  "${compose[@]}" down --volumes --remove-orphans || true
}
trap cleanup EXIT

"${compose[@]}" config --quiet
"${compose[@]}" up --detach --build

for attempt in {1..60}; do
  if "${compose[@]}" exec -T elasticsearch curl -fsS --max-time 4 \
      'http://localhost:9200/filebeat-*/_search?size=5' 2>/dev/null \
      | jq -e 'any(.hits.hits[]; ._source.json as $event |
          $event.message == "Hello" and
          ($event.contextMap.counter | type == "string") and
          ._source["@timestamp"] != null)' >/dev/null \
      && curl -fsS --max-time 4 'http://localhost:5601/api/status' 2>/dev/null \
      | jq -e '.status.overall.level == "available"' >/dev/null; then
    echo "Log4j event reached Elasticsearch and Kibana is ready."
    exit 0
  fi
  sleep 3
done
echo "Timed out waiting for a Filebeat event and Kibana readiness." >&2
exit 1
