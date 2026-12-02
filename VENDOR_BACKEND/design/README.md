# Vendor backend system design

This folder is the implementation guide for the existing vendor microservice tree. It keeps the current service folders and documents the boundary, database, framework and workflow for each one.

Start with [00-system-design.md](./00-system-design.md), then read the section documents and the matching files in [services/](./services/).

```text
VENDOR_BACKEND/
├── design/
├── vendor-backend-api-gateway/        # NestJS edge gateway
├── vendor-backend-identity-service/   # NestJS + PostgreSQL
├── vendor-backend-vendor-service/     # existing Express CRUD; migrate incrementally
├── vendor-backend-vendor-admin-service/# NestJS admin workflows
├── vendor-backend-payment-service/    # NestJS payment adapters
├── vendor-backend-subscription-service/# NestJS subscriptions
├── vendor-backend-notification-service/# NestJS + RabbitMQ workers
├── vendor-backend-activity-service/   # NestJS activity/audit
└── vendor-backend-redis-infrastructure/
```
