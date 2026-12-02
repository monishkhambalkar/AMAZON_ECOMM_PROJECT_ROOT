# Vendor observability and testing

Use structured request/response logs with redaction, OpenTelemetry traces, Prometheus/Grafana dashboards and alerts for API latency, error rate, payment failures, queue depth, Kafka lag and import failures. `/health` is liveness; `/ready` checks dependencies.

Jest covers unit, integration, contract and e2e tests. Use Testcontainers and k6. Test retry, idempotency, webhook replay and database migration rollback paths.
