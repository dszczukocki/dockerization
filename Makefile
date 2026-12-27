# Entry point for the tutorial. Every step: make <number>  (default app: java)
#   make 04            build step 04 for the default app
#   make 04 APP=java   same, explicit
#   make compare       size/layer table of everything built so far
#   make clean         remove everything the tutorial created
APP ?= java

.PHONY: check compare clean registry-up registry-down \
        01 02 03 04 05 06 07 08 09 10 11 12 13 14 15 16 17 18 \
        19 20 21 22 final

COMPOSE := docker compose -f steps/15-compose/compose.yaml

check:
	bash scripts/check-prereqs.sh

01 02 03 04 06 07 08:
	bash -c 'source scripts/lib.sh && build_step $@ $(APP)'

# step 05 builds every runtime variant in its dir so you can compare them
# side by side (java: alpine/distroless/jlink; node: alpine/distroless)
05:
	bash -c 'source scripts/lib.sh && build_step_variants 05 $(APP)'

# step 09 is command-driven: we start the registry, you do the tagging/pushing
09: registry-up
	@echo
	@echo "Registry is up at localhost:5001 — now follow steps/09-tag-push-pull/README.md"

10:
	bash scripts/scan.sh dockerization/app:01-$(APP) dockerization/app:final-$(APP)

11: registry-up
	bash steps/11-sbom-provenance/build-with-attestations.sh $(APP)

12:
	bash scripts/lint.sh steps/01-naive/$(APP)/Dockerfile final/$(APP)/Dockerfile

# step 13 is command-driven: it reuses the final image, no new Dockerfile
13: final
	@echo
	@echo "Now follow steps/13-capabilities/README.md"

# step 15 orchestrates the final image with a Postgres dependency, no new Dockerfile
15: final
	APP=$(APP) $(COMPOSE) up -d
	@echo
	@echo "Stack up — follow steps/15-compose/README.md. Tear down with:"
	@echo "  $(COMPOSE) down -v"

# step 16 is command-driven: run-time flags on the final image, no new Dockerfile
16: final
	@echo
	@echo "Now follow steps/16-readonly/README.md (--read-only + --tmpfs)"

# step 17 reuses the final build (which now stamps OCI labels from git), then inspects
17: final
	@echo
	@echo "Now follow steps/17-provenance-labels/README.md (docker inspect the labels)"

# step 18 runs the whole tutorial as one gated pipeline (lint, build, scan, sign)
18:
	bash scripts/ci.sh $(APP)

# step 19 gates the image on tests run inside a build stage
19:
	bash -c 'source scripts/lib.sh && build_step 19 $(APP)'

# step 20 is command-driven: run the final image under a memory limit, no new Dockerfile
20: final
	@echo
	@echo "Now follow steps/20-oom/README.md (--memory limits and exit 137)"

# step 21 needs the container-driver builder + local registry for registry-backed cache
21: registry-up
	bash scripts/builder.sh ensure
	@echo
	@echo "Builder + registry up — now follow steps/21-registry-cache/README.md"

# step 22 is command-driven: it debugs step 05's shell-less distroless image
22:
	bash -c 'source scripts/lib.sh && build_step 05 $(APP) distroless'
	@echo
	@echo "Now follow steps/22-debug-shell-less/README.md"

14: registry-up final
	bash scripts/sign.sh $(APP)

# (17) feed git provenance into the OCI labels the final Dockerfile declares.
# "" is the (empty) variant suffix; everything after it is forwarded to docker build.
final:
	bash -c 'source scripts/lib.sh && build_step final $(APP) "" \
	  --build-arg VCS_REF="$$(git rev-parse --short HEAD 2>/dev/null || echo unknown)" \
	  --build-arg SOURCE_URL="$$(git remote get-url origin 2>/dev/null || echo local)" \
	  --build-arg BUILD_DATE="$$(date -u +%Y-%m-%dT%H:%M:%SZ)"'

compare:
	bash scripts/compare.sh

registry-up:
	bash scripts/registry.sh up

registry-down:
	bash scripts/registry.sh down

clean:
	bash scripts/cleanup.sh
