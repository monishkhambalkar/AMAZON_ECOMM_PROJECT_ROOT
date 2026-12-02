# Vendor migration plan

1. Document the current Express routes and freeze compatibility contracts.
2. Add TypeScript DTOs, application services, tests, health/readiness and structured logging.
3. Move persistence behind repositories and add an outbox without changing routes.
4. Extract product, inventory and pricing into NestJS services one context at a time.
5. Switch gateway routing using feature flags and compare metrics.
6. Decommission Express only after traffic, data and rollback checks pass.

Do not change `vendor-backend-vendor-service` to Next.js; Next.js is not needed for this backend and was excluded by the project requirements.
