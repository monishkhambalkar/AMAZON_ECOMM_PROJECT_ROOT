# vendor-backend-vendor-service

**Current framework:** Express; keep it during migration. **Target:** NestJS + TypeScript when extraction is justified. **Database:** PostgreSQL, with MySQL compatibility only if required by legacy data.

Owns product/category/SKU CRUD and vendor-facing catalog rules. Add DTO validation, repositories, transactions, outbox, idempotency, tests and OpenAPI before moving modules. It must publish product/price/inventory facts for buyer projections.
