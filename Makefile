.DEFAULT_GOAL := help
.PHONY: help up down logs ps format lint-py typecheck-py test-py check-py lint-web typecheck-web check-web check install format-web format-check-web precommit

help: ## Show this help
	@grep -E '^[a-zA-Z_-]+:.*## ' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*## "} {printf "  %-16s %s\n", $$1, $$2}'

install: ## Install Python dependencies
	uv sync

format-web: ## Prettier format check
	pnpm -C web run format:check

format-check-web: ## Prettier: check only, changes nothing
	pnpm -C web run format:check

# --- Docker (works after Step 6) ---
up: ## Start all containers in the background
	docker compose up -d --build

down: ## Stop containers (keeps the database volume)
	docker compose down

logs: ## Follow container logs
	docker compose logs -f

ps: ## Show container status
	docker compose ps

# --- Python (works after Step 4c) ---
format: ## Auto-format and auto-fix Python code
	uv run ruff format .
	uv run ruff check --fix .

lint-py: ## Ruff lint and format check (changes nothing)
	uv run ruff check .
	uv run ruff format --check .

typecheck-py: ## mypy
	uv run mypy core api

test-py: ## pytest
	uv run pytest

check-py: lint-py typecheck-py test-py ## All Python checks

# --- Web (works after Step 4d) ---
lint-web: ## ESLint
	pnpm -C web lint

typecheck-web: ## TypeScript type check
	pnpm -C web exec next typegen && pnpm -C web exec tsc --noEmit

check-web: lint-web typecheck-web format-check-web ## All web checks

check: check-py check-web ## Everything, run before every commit or PR

precommit: ## Run all pre-commit hooks on every file
	uv run pre-commit run --all-files
