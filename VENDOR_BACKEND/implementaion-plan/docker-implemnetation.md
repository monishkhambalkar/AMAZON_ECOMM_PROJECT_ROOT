# Docker Implementation Guide for Vendor Backend

This guide is for the Vendor Backend project in this repository. It explains the local Docker workflow, how to rebuild one service, and how to build and deploy the same image to AWS.

## 1. Target architecture

Application services:

| Service | Local port | Purpose |
|---|---:|---|
| API Gateway | 3000 | Public API entry point |
| Identity Service | 3001 | Authentication and identity |
| Vendor Service | 3002 | Vendor operations |
| Vendor Admin Service | 3003 | Vendor administration |
| Subscription Service | 3004 | Subscription operations |
| Payment Service | 3005 | Payments and callbacks |
| Notification Service | 3006 | Notifications |
| Activity Service | 3007 | Activity and audit events |
| Redis | 6379 | Shared cache and short-lived data |

The target design is:

```text
Client
  |
  v
Nginx container (public edge, TLS later)
  |
  v
API Gateway container
  |
  +--> identity-service
  +--> vendor-service
  +--> vendor-admin-service
  +--> subscription-service
  +--> payment-service
  +--> notification-service
  +--> activity-service
  |
  +--> central Redis
  +--> local MySQL/MongoDB
  +--> local Kafka after HTTP flows are stable
```

Nginx and API Gateway are different:

- Nginx is the edge reverse proxy. It owns the public port and forwards requests.
- API Gateway is application code. It handles authentication, validation, routing, and service policies.
- They may run together. Nginx does not replace the API Gateway.

Use Docker Compose locally. For production, run application containers on ECS or EC2 and prefer managed AWS stateful services:

- MySQL: RDS or Aurora
- Redis: ElastiCache
- Kafka: MSK
- MongoDB: MongoDB Atlas or another managed provider

Do not start with Kubernetes. First make Docker Compose, health checks, image tags, and rollback work.

## 2. Install the required tools

On a new machine install:

- Git
- Docker Engine or Docker Desktop
- Docker Compose v2

Verify:

```bash
git --version
docker --version
docker compose version
```

Open the repository:

```bash
cd /var/www/a_practice/AMAZON_E-COMMERCE/VENDOR/VENDOR_BACKEND
```

## 3. Docker rules

1. One container runs one service or infrastructure process.
2. Each service keeps its own `package.json` and lock file.
3. Inside Docker, use service names instead of `localhost`.
4. Publish ports only for public entry points and local debugging.
5. Never commit `.env`, passwords, private keys, `node_modules`, logs, or database data.
6. Use Git SHA or release tags for production images, never `latest`.
7. Store persistent data in named Docker volumes locally.
8. Add health endpoints and health checks before production deployment.

Inside Docker:

```env
REDIS_HOST=redis
PAYMENT_SERVICE_URL=http://payment-service:3005
```

When running directly on the host, the equivalent may be:

```env
REDIS_HOST=localhost
PAYMENT_SERVICE_URL=http://localhost:3005
```

Keep these values in environment files, not source code.

## 4. Dockerfile for each service

Create a `Dockerfile` in each service folder. Use this pattern for NestJS services:

```dockerfile
FROM node:22-alpine AS build

WORKDIR /app
COPY package*.json ./
RUN npm ci
COPY . .
RUN npm run build

FROM node:22-alpine AS production
WORKDIR /app
ENV NODE_ENV=production
COPY package*.json ./
RUN npm ci --omit=dev && npm cache clean --force
COPY --from=build /app/dist ./dist
USER node
CMD ["node", "dist/main.js"]
```

For the existing Express Vendor Service, use its real start file. For example:

```dockerfile
FROM node:22-alpine
WORKDIR /app
COPY package*.json ./
RUN npm ci --omit=dev
COPY . .
USER node
CMD ["node", "server.js"]
```

Add `.dockerignore` to each service:

```text
node_modules
npm-debug.log
coverage
.env
.env.*
!.env.example
.git
logs
```

## 5. Environment files

Create `.env.example` and commit it. Create `.env` locally and do not commit it.

```env
NODE_ENV=development

REDIS_HOST=redis
REDIS_PORT=6379
REDIS_PASSWORD=

IDENTITY_SERVICE_URL=http://identity-service:3001
VENDOR_SERVICE_URL=http://vendor-service:3002
VENDOR_ADMIN_SERVICE_URL=http://vendor-admin-service:3003
SUBSCRIPTION_SERVICE_URL=http://subscription-service:3004
PAYMENT_SERVICE_URL=http://payment-service:3005
NOTIFICATION_SERVICE_URL=http://notification-service:3006
ACTIVITY_SERVICE_URL=http://activity-service:3007

MYSQL_HOST=mysql
MYSQL_PORT=3306
MONGODB_HOST=mongodb
MONGODB_PORT=27017
KAFKA_BROKERS=kafka:9092
```

Create the local file:

```bash
cp .env.example .env
```

Never put JWT secrets, payment keys, database passwords, AWS credentials, or private keys in Git. Use AWS Secrets Manager or Systems Manager Parameter Store in production.

## 6. First Docker Compose milestone

Create `docker-compose.yml` in the repository root. Start with services and Redis; add databases, Kafka, and Nginx later.

```yaml
services:
  api-gateway:
    build: ./vendor-backend-api-gateway
    env_file: .env
    ports:
      - "3000:3000"
    depends_on:
      - identity-service
      - vendor-service
    networks: [vendor-backend]

  identity-service:
    build: ./vendor-backend-identity-service
    env_file: .env
    expose: ["3001"]
    networks: [vendor-backend]

  vendor-service:
    build: ./vendor-backend-vendor-service
    env_file: .env
    expose: ["3002"]
    networks: [vendor-backend]

  vendor-admin-service:
    build: ./vendor-backend-vendor-admin-service
    env_file: .env
    expose: ["3003"]
    networks: [vendor-backend]

  subscription-service:
    build: ./vendor-backend-subscription-service
    env_file: .env
    expose: ["3004"]
    networks: [vendor-backend]

  payment-service:
    build: ./vendor-backend-payment-service
    env_file: .env
    expose: ["3005"]
    networks: [vendor-backend]

  notification-service:
    build: ./vendor-backend-notification-service
    env_file: .env
    expose: ["3006"]
    networks: [vendor-backend]

  activity-service:
    build: ./vendor-backend-activity-service
    env_file: .env
    expose: ["3007"]
    networks: [vendor-backend]

  redis:
    image: redis:7-alpine
    command: redis-server --appendonly yes
    ports:
      - "6379:6379"
    volumes:
      - redis-data:/data
    healthcheck:
      test: ["CMD", "redis-cli", "ping"]
      interval: 5s
      timeout: 3s
      retries: 10
    networks: [vendor-backend]

networks:
  vendor-backend:
    name: vendor-backend-network

volumes:
  redis-data:
```

Adjust the service command, port, and health route to match the actual application. Compose cannot make an application listen on a port that the application does not use.

Use one shared Redis deployment with namespaced keys:

```text
identity:session:<id>
vendor:products:<vendorId>:<page>
payment:idempotency:<requestId>
subscription:plan:<id>
```

## 7. Start and verify locally

```bash
docker compose up -d --build
docker compose ps
docker compose logs --tail=100 api-gateway
docker compose logs --tail=100 payment-service
```

Call the health endpoint implemented by the gateway:

```bash
curl http://localhost:3000/health
docker compose exec redis redis-cli ping
```

Expected Redis result:

```text
PONG
```

Useful lifecycle commands:

```bash
docker compose stop       # stop, keep containers and volumes
docker compose down       # remove containers and network, keep volumes
docker compose down -v    # also delete local named-volume data
```

Do not use `docker compose down -v` unless deleting local data is intentional.

## 8. Daily development workflow

After changing one service, rebuild only that service:

```bash
docker compose up -d --build payment-service
docker compose logs -f payment-service
```

If dependencies or the Dockerfile changed and the cache is stale:

```bash
docker compose build --no-cache payment-service
docker compose up -d payment-service
```

Run a shell inside a container:

```bash
docker compose exec payment-service sh
```

Rebuild everything only after shared Docker configuration changes:

```bash
docker compose build
docker compose up -d
```

Useful inspection commands:

```bash
docker compose ps
docker compose images
docker image ls
docker network inspect vendor-backend-network
docker volume ls
docker system df
```

Do not run `docker system prune --volumes` casually because it can delete local data.

## 9. Add a new service

1. Create its service folder and `package.json`.
2. Add a `Dockerfile` and `.dockerignore`.
3. Add the service to Compose.
4. Add its URL to `.env.example`.
5. Add a health endpoint.
6. Build only the new service.
7. Test communication through the API Gateway.
8. Commit the source, Docker files, Compose change, and documentation.

```bash
docker compose up -d --build new-service
```

## 10. Add local databases

Add these only after the services and Redis work:

```yaml
  mysql:
    image: mysql:8.4
    environment:
      MYSQL_ROOT_PASSWORD: ${MYSQL_ROOT_PASSWORD}
      MYSQL_DATABASE: vendor_backend
    volumes:
      - mysql-data:/var/lib/mysql
    ports:
      - "3306:3306"
    networks: [vendor-backend]

  mongodb:
    image: mongo:8
    environment:
      MONGO_INITDB_ROOT_USERNAME: ${MONGO_ROOT_USERNAME}
      MONGO_INITDB_ROOT_PASSWORD: ${MONGO_ROOT_PASSWORD}
    volumes:
      - mongo-data:/data/db
    ports:
      - "27017:27017"
    networks: [vendor-backend]
```

Declare the volumes:

```yaml
volumes:
  redis-data:
  mysql-data:
  mongo-data:
```

One local MySQL container may contain `identity_db`, `vendor_db`, `payment_db`, and `subscription_db`. Each service owns its database and must not query another service's tables directly.

## 11. Add Kafka

Add Kafka after synchronous HTTP flows are tested. Kafka is for events, not every request.

Good events include:

```text
payment.completed
subscription.created
vendor.created
notification.requested
activity.recorded
```

Use HTTP when the caller needs an immediate response. Use Kafka when another service can react asynchronously. Pin the Kafka image version and use:

```env
KAFKA_BROKERS=kafka:9092
```

Validate it before moving real business events:

```bash
docker compose ps kafka
docker compose logs kafka
```

## 12. Add Nginx

First make `http://localhost:3000` work. Then add `docker/nginx/default.conf`:

```nginx
server {
    listen 80;
    server_name localhost;

    location / {
        proxy_pass http://api-gateway:3000;
        proxy_http_version 1.1;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }
}
```

Add the Nginx service:

```yaml
  nginx:
    image: nginx:1.27-alpine
    ports:
      - "80:80"
    volumes:
      - ./docker/nginx/default.conf:/etc/nginx/conf.d/default.conf:ro
    depends_on:
      - api-gateway
    networks: [vendor-backend]
```

Test:

```bash
docker compose up -d nginx
curl http://localhost/health
```

If host Nginx already owns port `80`, stop it or temporarily map `8080:80` and use `http://localhost:8080`.

## 13. Test before committing

For a changed service:

```bash
cd vendor-backend-payment-service
npm test
npm run build
cd ..
docker compose up -d --build payment-service
curl http://localhost:3000/health
```

Review and commit normally:

```bash
git diff --check
git status
git add .
git commit -m "Update payment service"
git push origin <your-branch>
```

Docker does not change the Git workflow. Commit Dockerfiles, Compose files, Nginx configuration, scripts, and documentation. Do not commit secrets, images, containers, volumes, or `node_modules`.

## 14. Build a deployable image

Tag images with the Git commit, not `latest`:

```bash
git rev-parse --short HEAD
docker build \
  -t vendor-payment-service:<git-sha> \
  ./vendor-backend-payment-service
```

Example tags:

```text
vendor-payment-service:abc1234
vendor-payment-service:v1.0.0
```

The image contains application code and dependencies. Secrets are provided at runtime.

## 15. AWS deployment

Recommended production shape:

```text
Application Load Balancer
          |
          v
ECS Fargate or EC2 containers
          |
          +--> API Gateway and application services
          +--> RDS MySQL
          +--> ElastiCache Redis
          +--> managed Kafka
          +--> managed MongoDB
```

### First learning deployment: EC2 with Compose

1. Create a VPC, subnets, security groups, and an EC2 instance.
2. Attach an IAM role that can pull from ECR. Do not store AWS keys in Git.
3. Install Docker and the Compose plugin on EC2.
4. Allow HTTP/HTTPS from the load balancer. Allow SSH only from your administration IP.
5. Build and test images in CI or locally.
6. Push images to ECR.
7. Put production values in Secrets Manager or Parameter Store.
8. Pull the exact image tag on EC2.
9. Start only the changed service.
10. Check health endpoints, logs, and rollback readiness.

Create an ECR repository and push an image:

```bash
aws ecr create-repository --repository-name vendor-payment-service

aws ecr get-login-password --region <region> \
  | docker login --username AWS --password-stdin <account>.dkr.ecr.<region>.amazonaws.com

docker tag vendor-payment-service:<git-sha> \
  <account>.dkr.ecr.<region>.amazonaws.com/vendor-payment-service:<git-sha>

docker push \
  <account>.dkr.ecr.<region>.amazonaws.com/vendor-payment-service:<git-sha>
```

Use a production Compose file with `image:`, not `build:`:

```yaml
services:
  payment-service:
    image: <account>.dkr.ecr.<region>.amazonaws.com/vendor-payment-service:${PAYMENT_IMAGE_TAG}
    env_file: .env.production
    restart: unless-stopped
```

On EC2:

```bash
docker compose pull payment-service
docker compose up -d payment-service
docker compose ps
docker compose logs --tail=100 payment-service
```

Do not build source on the production server. CI builds and tests the image, pushes it to ECR, and AWS pulls that exact tag.

### ECS Fargate deployment

Move to ECS when you need service-by-service scaling and less server maintenance:

1. Create one ECR repository per service.
2. Build and push an image from CI.
3. Create an ECS task definition with CPU, memory, port, environment variables, secrets, and health checks.
4. Run the service in private subnets.
5. Attach the Application Load Balancer only to the public API Gateway.
6. Keep internal services private.
7. Send container logs to CloudWatch.
8. Deploy a new task definition revision for each image tag.
9. Wait for health checks before completing deployment.

## 16. AWS stateful services

Use RDS for production MySQL with private networking, encryption, backups, monitoring, and restricted security groups.

Use ElastiCache for production Redis with authentication, private networking, encryption where supported, and access limited to application services.

Use MSK or another managed provider for production Kafka. Plan topics, partitions, retention, consumer groups, retries, and dead-letter handling.

Use MongoDB Atlas or another managed MongoDB provider with backups and restricted network access.

Only the endpoints change between local and AWS. The application code should remain the same.

## 17. CI/CD workflow

```text
Change code
   |
Run tests locally
   |
Commit and push
   |
CI runs tests and builds image
   |
CI tags image with Git SHA
   |
CI pushes image to ECR
   |
Deploy one service
   |
Run health and smoke checks
```

CI should:

1. Check out the commit.
2. Install dependencies from lock files.
3. Run lint, tests, and builds.
4. Build the Docker image.
5. Run a container or Compose smoke test.
6. Push to ECR only after checks pass.
7. Deploy the immutable Git SHA tag.
8. Report success or failure.

A Payment Service change should not require restarting every service.

## 18. Complete change-to-deployment routine

Local:

```bash
docker compose up -d
docker compose up -d --build payment-service
docker compose logs -f payment-service
cd vendor-backend-payment-service
npm test
npm run build
cd ..
curl http://localhost:3000/health
```

Commit:

```bash
git diff --check
git status
git add .
git commit -m "Update payment service"
git push origin <your-branch>
```

CI then builds, tags, tests, pushes, and deploys the image.

Rollback by deploying the previous known-good Git SHA:

```bash
PAYMENT_IMAGE_TAG=<previous-good-git-sha> docker compose pull payment-service
PAYMENT_IMAGE_TAG=<previous-good-git-sha> docker compose up -d payment-service
```

For ECS, select the previous task definition revision or image tag. Rollback should not require rebuilding source code.

## 19. Implementation order

1. Dockerize API Gateway and Vendor Service.
2. Run those two services with Redis.
3. Verify communication using Docker service names.
4. Add Identity, Vendor Admin, Subscription, Payment, Notification, and Activity one at a time.
5. Add health endpoints and health checks.
6. Add local MySQL and MongoDB with named volumes.
7. Add Kafka and test one producer and consumer.
8. Add Nginx in front of the API Gateway.
9. Add CI image builds and ECR pushes.
10. Deploy to an AWS test environment.
11. Move production stateful services to managed AWS services.
12. Add TLS, monitoring, alarms, backups, and rollback checks.

## 20. Final checklist

- [ ] Every service has a Dockerfile and `.dockerignore`.
- [ ] `npm ci` works from every service lock file.
- [ ] Services bind to `0.0.0.0`, not only `localhost`.
- [ ] Internal URLs use Compose service names.
- [ ] Health endpoints exist.
- [ ] Redis keys are namespaced.
- [ ] Local data uses named volumes.
- [ ] `.env` and secrets are ignored by Git.
- [ ] A changed service can be rebuilt independently.
- [ ] CI builds the image that AWS runs.
- [ ] Images use Git SHA or release tags.
- [ ] AWS secrets use Secrets Manager or Parameter Store.
- [ ] Production databases have backups and restricted access.
- [ ] Logs, smoke tests, and rollback steps are documented.

The desired repeatable process is:

```text
clone repository
create .env
docker compose up
change one service
rebuild one service
test
git push
CI builds and tags image
AWS runs that exact image
```
