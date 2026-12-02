# Vendor backend — final system design

## Boundary

The vendor platform manages seller identity, onboarding, products, categories, stock, prices, orders, payments, subscriptions, notifications, activity and admin operations. The vendor React dashboard calls only the API gateway; services do not share tables.

## Framework policy

Use NestJS + TypeScript for the gateway and all new domain services. Keep `vendor-backend-vendor-service` on Express while it contains the existing product/category CRUD. Add a typed application layer and tests first, then extract modules behind the same REST contract. It may be migrated to NestJS later, but a rewrite is not required for scale.

Existing JavaScript remains supported inside the Express service; new modules should be TypeScript. Use Prisma for PostgreSQL/MySQL access and Mongoose/native MongoDB access for document data.

## Data policy

PostgreSQL is the source of truth for vendor accounts, product ownership, SKU/pricing, inventory, subscriptions, payment ledger and order workflows. MySQL is retained for existing legacy tables/read compatibility only. MongoDB is for flexible audit/activity documents, chat and import job results. Redis is cache, lock, idempotency, BullMQ and rate-limit state. Elasticsearch/OpenSearch serves product search and autocomplete. Cassandra is a later option for very large append-only activity, not a day-one dependency.

## Workflows

- Product publish: vendor service validates → PostgreSQL transaction + outbox → Kafka `product.published` → search indexer and buyer catalog projection.
- Stock change: inventory transaction locks SKU row → emits `inventory.changed` → buyer cache invalidation; checkout revalidates against the inventory owner.
- Payment: payment service selects a healthy provider through an adapter, writes a ledger and idempotency record, and emits status events. Webhooks are authenticated and processed through RabbitMQ with DLQ.
- Notifications/imports: RabbitMQ command queues with manual ACK, retry policy and dead-letter queues. Kafka is used for durable facts and replayable projections, not request/response jobs.

## Deployment

Docker Compose is the local baseline. AWS uses ECS/Fargate, ALB, RDS PostgreSQL, ElastiCache Redis, MSK Kafka, Amazon MQ RabbitMQ, OpenSearch, S3, CloudFront, Secrets Manager and CloudWatch. Jenkins builds each changed service, runs Jest/typecheck/contract tests, publishes immutable images and deploys through staging before production approval.
