# vendor-backend-activity-service

**Framework:** NestJS + TypeScript. **Store:** MongoDB for flexible audit/activity documents; Cassandra is a future migration option for proven high-volume append-only workloads.

Consumes domain events, writes immutable activity records, supports tenant/time-range queries and exports. It is not the source of truth for domain state and must tolerate replayed events.
