#!/usr/bin/env bash
# ==============================================================================
# Live Production Docker Deployment Script for Vendor Backend Architecture
# ==============================================================================
# Switches environment configuration to env.live across all microservices,
# validates configuration, builds production images, and deploys containers.
# Suitable for automated execution via Jenkins CI/CD or manual live deployment.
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
ENV_FILE_LIVE="$ROOT_DIR/env.live"
TARGET_ENV="$ROOT_DIR/.env"

COMPOSE_FILE="$ROOT_DIR/docker-compose.prod.yml"
if [[ ! -f "$COMPOSE_FILE" ]]; then
  COMPOSE_FILE="$ROOT_DIR/docker-compose.yml"
fi

echo -e "${BOLD}${BLUE}======================================================================${NC}"
echo -e "${BOLD}${BLUE}       STARTING LIVE PRODUCTION DOCKER DEPLOYMENT (env.live)          ${NC}"
echo -e "${BOLD}${BLUE}======================================================================${NC}\n"

# ------------------------------------------------------------------------------
# 1. Validate Prerequisite Files
# ------------------------------------------------------------------------------
if [[ ! -f "$ENV_FILE_LIVE" ]]; then
  echo -e "${RED}[ERROR] Live production environment file missing: $ENV_FILE_LIVE${NC}"
  exit 1
fi

if [[ ! -f "$COMPOSE_FILE" ]]; then
  echo -e "${RED}[ERROR] No Docker Compose file found in $ROOT_DIR${NC}"
  exit 1
fi

# ------------------------------------------------------------------------------
# 2. Verify Docker & Docker Compose Status
# ------------------------------------------------------------------------------
echo -e "${BLUE}[STEP 1/6] Validating Docker & Docker Compose engine...${NC}"
if ! command -v docker &> /dev/null; then
  echo -e "${RED}[ERROR] Docker CLI is not installed or not in PATH.${NC}"
  exit 1
fi

if ! docker info &> /dev/null; then
  echo -e "${RED}[ERROR] Docker daemon is not running.${NC}"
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
echo -e "${GREEN}[OK] Docker engine ready. Using compose file: $(basename "$COMPOSE_FILE")${NC}\n"

# ------------------------------------------------------------------------------
# 3. Apply Live Production Environment Config (env.live -> .env & Services)
# ------------------------------------------------------------------------------
echo -e "${BLUE}[STEP 2/6] Applying live production environment settings (env.live -> .env)...${NC}"
cp "$ENV_FILE_LIVE" "$TARGET_ENV"
echo -e "${GREEN}[OK] Root environment updated: $TARGET_ENV${NC}"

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
    cp "$ENV_FILE_LIVE" "$SERVICE_DIR/.env"
    echo -e "  - Configured ${YELLOW}$SERVICE${NC} with production env settings."
  fi
done
echo -e "${GREEN}[OK] All microservices synced with env.live configuration.${NC}\n"

# ------------------------------------------------------------------------------
# 4. Validate Production Compose File Syntax
# ------------------------------------------------------------------------------
echo -e "${BLUE}[STEP 3/6] Validating Compose file syntax...${NC}"
$COMPOSE_CMD --env-file "$ENV_FILE_LIVE" -f "$COMPOSE_FILE" config > /dev/null
echo -e "${GREEN}[OK] Compose file syntax validation passed.${NC}\n"

# ------------------------------------------------------------------------------
# 5. Build Production Images
# ------------------------------------------------------------------------------
echo -e "${BLUE}[STEP 4/6] Building production Docker images...${NC}"
$COMPOSE_CMD --env-file "$ENV_FILE_LIVE" -f "$COMPOSE_FILE" build "$@"
echo -e "${GREEN}[OK] Production Docker images built successfully.${NC}\n"

# ------------------------------------------------------------------------------
# 6. Deploy & Launch Containers
# ------------------------------------------------------------------------------
echo -e "${BLUE}[STEP 5/6] Deploying production containers...${NC}"
docker network create vendor-backend-network 2>/dev/null || true
$COMPOSE_CMD --env-file "$ENV_FILE_LIVE" -f "$COMPOSE_FILE" up -d --remove-orphans "$@"

echo -e "\n${BLUE}[STEP 6/6] Verifying running container deployment status...${NC}"
$COMPOSE_CMD -f "$COMPOSE_FILE" ps

echo -e "\n${BOLD}${GREEN}======================================================================${NC}"
echo -e "${BOLD}${GREEN}   LIVE PRODUCTION DEPLOYMENT SUCCESSFULLY EXECUTED!                  ${NC}"
echo -e "${BOLD}${GREEN}======================================================================${NC}"
echo -e "${YELLOW}Jenkins / Deployment Post-Check Commands:${NC}"
echo -e "  - Container Health Status:   ${BOLD}$COMPOSE_CMD -f $(basename "$COMPOSE_FILE") ps${NC}"
echo -e "  - Tail Production Logs:      ${BOLD}$COMPOSE_CMD -f $(basename "$COMPOSE_FILE") logs --tail=100 -f${NC}"
echo -e ""
