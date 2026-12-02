# Vendor events and jobs

Kafka is the durable event log for product, inventory, price, order, subscription and payment facts. RabbitMQ is for notification, webhook, bulk import and retry commands. Use durable queues, manual ACK, exponential retries and DLQ. BullMQ on Redis handles scheduled imports, report generation and cleanup jobs.

Every event has `eventId`, `eventType`, `version`, `occurredAt`, `aggregateId`, `producer` and `correlationId`.
