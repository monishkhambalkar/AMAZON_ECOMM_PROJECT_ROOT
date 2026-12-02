# vendor-backend-notification-service

**Framework:** NestJS + TypeScript. **Store:** PostgreSQL templates/preferences; RabbitMQ queues.

Consumes vendor/order/payment/subscription events, selects email/SMS/push providers, manually ACKs after durable delivery, retries transient failures and sends poison messages to a DLQ.
