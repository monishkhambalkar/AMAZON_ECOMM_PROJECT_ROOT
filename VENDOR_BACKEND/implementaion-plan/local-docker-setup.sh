#!/usr/bin/env bash
# ==============================================================================
# Local Docker Setup Script for Vendor Backend Architecture
# ==============================================================================
# Switches environment configuration from env.live to env.Local across all
# microservices and spins up the local Docker environment with one command.
# ==============================================================================

set -euo pipefail

# Define Colors for Terminal Output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
BOLD='\033[1m'
NC='\033[0m' # No Color

# Determine Root Directory
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ENV_FILE_LOCAL="$ROOT_DIR/env.Local"
TARGET_ENV="$ROOT_DIR/.env"
COMPOSE_FILE="$ROOT_DIR/docker-compose.yml"

echo -e "${BOLD}${BLUE}======================================================================${NC}"
echo -e "${BOLD}${BLUE}       STARTING LOCAL DOCKER ENVIRONMENT SETUP (env.Local)            ${NC}"
echo -e "${BOLD}${BLUE}======================================================================${NC}\n"

# ------------------------------------------------------------------------------
# 1. Validate Prerequisite Files
# ------------------------------------------------------------------------------
if [[ ! -f "$ENV_FILE_LOCAL" ]]; then
  echo -e "${RED}[ERROR] Local environment configuration file missing: $ENV_FILE_LOCAL${NC}"
  exit 1
fi

if [[ ! -f "$COMPOSE_FILE" ]]; then
  echo -e "${RED}[ERROR] Docker Compose configuration missing: $COMPOSE_FILE${NC}"
  exit 1
fi

# ------------------------------------------------------------------------------
# 2. Verify Docker & Docker Compose Installation
# ------------------------------------------------------------------------------
echo -e "${BLUE}[STEP 1/5] Checking Docker & Docker Compose status...${NC}"
if ! command -v docker &> /dev/null; then
  echo -e "${RED}[ERROR] Docker CLI is not installed or not in PATH.${NC}"
  exit 1
fi

if ! docker info &> /dev/null; then
  echo -e "${RED}[ERROR] Docker daemon is not running. Please start Docker Engine / Docker Desktop.${NC}"
  exit 1
fi

COMPOSE_CMD=""
if docker compose version &> /dev/null; then
  COMPOSE_CMD="docker compose"
elif command -v docker-compose &> /dev/null; then
  COMPOSE_CMD="docker-compose"
else
  echo -e "${RED}[ERROR] Neither 'docker compose' nor 'docker-compose' is available.${NC}"
  exit 1
fi
echo -e "${GREEN}[OK] Docker and $COMPOSE_CMD are ready.${NC}\n"

# ------------------------------------------------------------------------------
# 3. Apply Local Environment Config (env.Local -> .env & Services)
# ------------------------------------------------------------------------------
echo -e "${BLUE}[STEP 2/5] Applying local environment settings (env.Local -> .env)...${NC}"
cp "$ENV_FILE_LOCAL" "$TARGET_ENV"
echo -e "${GREEN}[OK] Root environment updated: $TARGET_ENV${NC}"

# List of microservice directories
SERVICES=(
  "vendor-backend-api-gateway"
  "vendor-backend-identity-service"
  "vendor-backend-vendor-service"
  "vendor-backend-vendor-admin-service"
  "vendor-backend-subscription-service"
  "vendor-backend-payment-service"
  "vendor-backend-notification-service"
  "vendor-backend-activity-service"
)

for SERVICE in "${SERVICES[@]}"; do
  SERVICE_DIR="$ROOT_DIR/$SERVICE"
  if [[ -d "$SERVICE_DIR" ]]; then
    cp "$ENV_FILE_LOCAL" "$SERVICE_DIR/.env"
    echo -e "  - Configured ${YELLOW}$SERVICE${NC} with local env settings."
  fi
done
echo -e "${GREEN}[OK] All microservices synced with env.Local configuration.${NC}\n"

# ------------------------------------------------------------------------------
# 4. Create Docker Network
# ------------------------------------------------------------------------------
echo -e "${BLUE}[STEP 3/5] Setting up Docker bridge network (vendor-backend-network)...${NC}"
docker network create vendor-backend-network 2>/dev/null || true
echo -e "${GREEN}[OK] Network ready.${NC}\n"

# ------------------------------------------------------------------------------
# 5. Build and Launch Containers
# ------------------------------------------------------------------------------
echo -e "${BLUE}[STEP 4/5] Building and starting local microservices & infrastructure...${NC}"
$COMPOSE_CMD --env-file "$ENV_FILE_LOCAL" -f "$COMPOSE_FILE" up -d --build "$@"

echo -e "\n${BLUE}[STEP 5/5] Checking container status...${NC}"
$COMPOSE_CMD -f "$COMPOSE_FILE" ps

echo -e "\n${BOLD}${GREEN}======================================================================${NC}"
echo -e "${BOLD}${GREEN}   LOCAL DOCKER ENVIRONMENT SETUP COMPLETE & READY FOR CODING!        ${NC}"
echo -e "${BOLD}${GREEN}======================================================================${NC}"
echo -e "${YELLOW}Useful lifecycle commands:${NC}"
echo -e "  - View live logs:            ${BOLD}$COMPOSE_CMD -f docker-compose.yml logs -f${NC}"
echo -e "  - View logs of single service: ${BOLD}$COMPOSE_CMD -f docker-compose.yml logs -f <service-name>${NC}"
echo -e "  - Rebuild single service:    ${BOLD}$COMPOSE_CMD -f docker-compose.yml up -d --build <service-name>${NC}"
echo -e "  - Stop local environment:    ${BOLD}$COMPOSE_CMD -f docker-compose.yml down${NC}"
echo -e ""
