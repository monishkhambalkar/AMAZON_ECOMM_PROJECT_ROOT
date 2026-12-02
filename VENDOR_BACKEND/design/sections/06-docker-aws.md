# Vendor Docker and AWS

Build each service as a small non-root Docker image. Compose runs local databases, Redis, Kafka, RabbitMQ and OpenSearch. AWS target: ECS/Fargate, ALB, RDS PostgreSQL/MySQL, ElastiCache, MSK, Amazon MQ, OpenSearch, S3, Secrets Manager and CloudWatch.

Jenkins runs install, lint, TypeScript compile, Jest, contract tests, security scan, image publish, staging deployment, smoke tests and an approval-gated production rollout.
