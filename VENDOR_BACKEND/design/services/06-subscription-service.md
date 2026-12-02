# vendor-backend-subscription-service

**Framework:** NestJS + TypeScript. **Database:** PostgreSQL.

Owns plans, entitlements, billing periods, invoices references and subscription state. Payment events drive state transitions; publish entitlement changes to gateway/admin consumers. Use a state machine and scheduled BullMQ jobs for renewal reminders.
