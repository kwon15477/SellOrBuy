# SellOrBuy - Docker Compose 단축 명령
#
# 사용법:  make <target>
# 도움말:  make help
#
# 개발: DB/Redis만 Docker로 띄우고 Spring Boot는 IntelliJ에서 dev,mysql,redis 프로필로 직접 실행.
# 전체: db + redis + backend 를 모두 컨테이너로 실행 (make up).
# 프론트엔드는 컨테이너화하지 않는다 (frontend/ 에서 npm run dev → localhost:3000).

COMPOSE_DIR := infra/compose
ENV_FILE    := $(COMPOSE_DIR)/.env
DC          := docker compose --env-file .env
BASE        := -f compose.yaml
# dev 는 단독 실행 (base 머지 안 함)
DEV         := -f compose.dev.yaml

# 부하 테스트(k6) — 루트 docker-compose.k6.yml (backend/.env 필요)
PERF_DC     := docker compose -f docker-compose.k6.yml
# make perf-run K6_SCRIPT=stress-test.js 로 교체 가능
K6_SCRIPT   ?= load-test.js

# 로컬 compose 명령은 infra/compose/.env 로 실행
define run
	cd $(COMPOSE_DIR) && $(DC) $(1)
endef

# 상태 확인/정리용: .env 가 없어도 동작하도록 .env.example 로 보간한다.
SAFE_ENV    := $(if $(wildcard $(ENV_FILE)),.env,.env.example)
define run_safe
	cd $(COMPOSE_DIR) && docker compose --env-file $(SAFE_ENV) $(1)
endef

.DEFAULT_GOAL := help
.PHONY: help check-env dev dev-down dev-logs dev-reset up down logs reset perf perf-run perf-down perf-reset ps all-down all-reset

## ─────────────── 공통 ───────────────

help: ## [공통] 이 도움말 출력
	@grep -E '^[a-zA-Z0-9_-]+:.*?## .*$$' $(MAKEFILE_LIST) \
		| awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-14s\033[0m %s\n", $$1, $$2}'

check-env: ## [공통] infra/compose/.env 존재 확인
	@if [ ! -f $(ENV_FILE) ]; then \
		echo "❌ $(ENV_FILE) 파일이 없습니다. 아래 명령으로 만든 뒤 값을 채우세요."; \
		echo "   cp $(COMPOSE_DIR)/.env.example $(ENV_FILE)"; \
		exit 1; \
	fi

## ─────────────── 개발 (DB/Redis만) ───────────────

dev: check-env ## [개발] DB/Redis 기동 (IntelliJ에서 백엔드 직접 실행)
# compose 가 실패하면 && 뒤 echo 가 실행되지 않고 if 문 전체가 실패로 끝나 make 도 실패한다.
	@if nc -z localhost 6379 >/dev/null 2>&1; then \
		$(call run,$(DEV) up -d db --wait) && \
		echo "✅ DB 기동 완료 → MySQL localhost:3306. Redis는 기존 localhost:6379를 사용합니다."; \
	else \
		$(call run,$(DEV) up -d db redis --wait) && \
		echo "✅ DB/Redis 기동 완료 → MySQL localhost:3306, Redis localhost:6379."; \
	fi
	@echo "   IntelliJ에서 dev,mysql,redis 프로필로 BackendApplication을 실행하세요."

dev-down: check-env ## [개발] DB/Redis 컨테이너 내리기 (데이터 유지)
	$(call run,$(DEV) down)

dev-logs: check-env ## [개발] DB/Redis 로그 실시간 보기
	$(call run,$(DEV) logs -f)

dev-reset: check-env ## [개발] DB/Redis 컨테이너와 볼륨 삭제 ⚠️ 데이터 전부 삭제
	$(call run,$(DEV) down -v)
	@echo "🗑️  DB/Redis 볼륨 삭제 완료. make dev 로 다시 기동하세요."

## ─────────────── 전체 스택 (db + redis + backend) ───────────────

up: check-env ## [전체] 백엔드 이미지 빌드 후 전체 스택 기동
	$(call run,$(BASE) up -d --build --wait)
	@echo "✅ 전체 스택 기동 완료 → http://localhost:8080 (BACKEND_PORT로 변경 가능)"

down: check-env ## [전체] 전체 스택 내리기 (데이터 유지)
	$(call run,$(BASE) down)

logs: check-env ## [전체] 백엔드 로그 실시간 보기
	$(call run,$(BASE) logs -f backend)

reset: check-env ## [전체] 전체 스택 컨테이너와 볼륨 삭제 ⚠️ 데이터 전부 삭제
	$(call run,$(BASE) down -v)
	@echo "🗑️  전체 스택 볼륨 삭제 완료. make up 으로 다시 기동하세요."

## ─────────────── 부하 테스트 (k6) ───────────────

# k6 compose 는 6379(Redis), 8080(backend)을 호스트에 연다. make dev / make up / IntelliJ 백엔드와 동시에 띄우지 않는다.
perf: ## [부하] k6용 backend + influxdb + grafana 기동 (backend/.env 필요)
	@for port in 6379 8080; do \
		if nc -z localhost $$port >/dev/null 2>&1; then \
			echo "❌ localhost:$$port 포트가 이미 사용 중입니다. k6 stack은 6379/8080을 씁니다."; \
			echo "   make dev-down / make down / IntelliJ 백엔드 / 기존 k6 stack(make perf-down)을 먼저 종료하세요."; \
			exit 1; \
		fi; \
	done
	$(PERF_DC) up -d --build --wait backend influxdb grafana
	@echo "📊 Grafana → http://localhost:3001"

perf-run: ## [부하] k6 실행 (기본 load-test.js, K6_SCRIPT=파일명 으로 변경)
	K6_SCRIPT=$(K6_SCRIPT) $(PERF_DC) run --rm k6

perf-down: ## [부하] k6 stack 내리기 (데이터 유지)
	$(PERF_DC) down

perf-reset: ## [부하] k6 stack 컨테이너와 볼륨 삭제
	$(PERF_DC) down -v

## ─────────────── 상태 / 정리 ───────────────

# 아래 세 타깃은 .env 없이도 동작하고, 한 스택이 실패해도 다음 스택으로 넘어간다(- 접두사).
ps: ## [공통] 실행 중인 컨테이너 상태 보기
	-$(call run_safe,$(DEV) ps)
	-$(call run_safe,$(BASE) ps)
	-$(PERF_DC) ps

all-down: ## [공통] 모든 컨테이너 내리기 (데이터 유지) — dev + 전체 + k6
	-$(call run_safe,$(DEV) down)
	-$(call run_safe,$(BASE) down)
	-$(PERF_DC) down

all-reset: ## [공통] 모든 컨테이너와 볼륨 삭제 ⚠️ 데이터 전부 삭제 — dev + 전체 + k6
	-$(call run_safe,$(DEV) down -v)
	-$(call run_safe,$(BASE) down -v)
	-$(PERF_DC) down -v
