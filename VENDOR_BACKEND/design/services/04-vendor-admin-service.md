# vendor-backend-vendor-admin-service

**Framework:** NestJS + TypeScript. **Database:** PostgreSQL.

Owns approval, moderation, seller onboarding and privileged admin workflows. Every action is RBAC-protected, audited and idempotent. It calls domain services through contracts rather than writing their tables.
