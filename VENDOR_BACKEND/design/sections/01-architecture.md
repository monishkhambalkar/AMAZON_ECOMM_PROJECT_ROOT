# Vendor architecture and boundaries

The React/Material UI dashboard calls `vendor-backend-api-gateway`. The gateway owns authentication, routing, rate limiting and request correlation. Domain services are private and independently deployable. Use REST at the edge and Kafka/RabbitMQ internally.

The existing Express `vendor-backend-vendor-service` remains the product/category CRUD boundary. New modules should be TypeScript and layered (`controller → application → domain → repository`) even before migration.
