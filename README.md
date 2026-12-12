# Log4j to Filebeat example

A small Java application writes one JSON event per second with Log4j. Filebeat reads the file and ships each event to Elasticsearch so you can inspect it in Kibana. The example adds a `counter` field through Log4j's thread context and uses the original log timestamp in Elasticsearch.

## Run the demo

You need Docker with the Compose v2 plugin. The default stack runs Elasticsearch, Kibana and Filebeat at the same version (9.6.0). Run:

```sh
docker compose up --build -d
```

Open [Kibana](http://localhost:5601). In **Stack Management → Data Views**, create a data view matching `filebeat-*` with `@timestamp` as its time field. In **Discover**, look for `json.message`, `json.contextMap.counter` and `json.timeMillis`. Give the stack a moment to start and Filebeat time to see the first few lines.

Kibana listens on port 5601 on the Docker host's network interfaces, so you can use the host's address from another device. This demo disables Elasticsearch authentication and TLS; **run it only on a trusted test network and do not expose it to the internet.** Elasticsearch itself has no published host port.

Use `docker compose down` to stop the demo without deleting volumes. The example does not rotate its log file; don't leave it running indefinitely. If you have volumes from the old 7.6.2 demo, stop that stack and use a new Compose project (for example `docker compose -p log4j-filebeat-v9 up --build -d`) rather than opening its Elasticsearch data with version 9.

## Verification

The Maven CI job checks the packaged Java logger. The Docker Compose smoke test additionally waits for Kibana and verifies that an example JSON event arrives in Elasticsearch via Filebeat without setting up a data view first.
