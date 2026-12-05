COMMIT  := $(shell GIT_CONFIG_GLOBAL=/dev/null git rev-parse --short=8 HEAD)
DATE    := $(or $(DATE),$(shell date '+%F'))
VER     := $(if $(VERSION),$(patsubst v%,%,$(VERSION)),$(shell date '+%Y.%m.%d').$(COMMIT)-SNAPSHOT)
REPO    := baraverkstad/journald-plus
TAG     := $(or $(VERSION),latest)
LABEL = @label() { \
	    if [ -t 1 ]; then \
	        printf '\n\033[38;5;57m─\033[38;5;93m─\033[38;5;129m─ \033[38;5;165m✦\033[0m'; \
	        printf ' \033[1;38;2;255;255;255m%s\033[0m ' "$${*}"; \
	        printf '\033[38;5;39m✦ \033[38;5;33m─\033[38;5;27m─\033[38;5;21m─\033[0m\n'; \
	    else \
	        printf '\n─── ✦ %s ✦ ───\n' "$${*}"; \
	    fi; \
}; label

.PHONY: all clean build test outdated publish

all:
	$(LABEL) Makefile commands 🌈
	@grep -E -A 1 '^#' Makefile | awk 'BEGIN { RS = "--\n"; FS = "\n" }; { sub("#+ +", "", $$1); sub(":.*", "", $$2); printf " · make %-18s- %s\n", $$2, $$1}'
	$(LABEL) Release builds 🚀
	@echo ' · make VERSION=v1.0.0 clean build test publish'

# Cleanup build artifacts
clean:
	$(LABEL) Cleaning build files
	rm -rf tmp

# Compile Go binary
build:
	$(LABEL) Building Go binary
	mkdir -p tmp/build
	CGO_ENABLED=0 go build -ldflags='-s -w' -o tmp/build/journald-plus .

# Run tests & code style checks
test:
	$(LABEL) Running tests and code style checks
	go vet ./...
	@test -z "$$(gofmt -l .)" || (echo "Formatting issues in: $$(gofmt -l . | xargs)"; exit 1)
	go test -timeout=1m ./...

# List outdated dependencies and code modernizations
outdated:
	$(LABEL) Go toolchain
	@echo "current: $$(go env GOVERSION)"
	@echo "latest:  $$(curl -sf 'https://go.dev/VERSION?m=text' | head -1)"
	$(LABEL) Go dependencies
	@go list -u -m all
	$(LABEL) Go modernizations
	@go fix -diff ./...

define publish-arch
	$(LABEL) Building linux/$(1) 📦
	mkdir -p tmp/plugin-$(1)/rootfs
	docker buildx build --platform linux/$(1) \
		--output type=local,dest=tmp/plugin-$(1)/rootfs .
	cp config.json tmp/plugin-$(1)/
	docker plugin create $(REPO):$(TAG)-$(1) tmp/plugin-$(1)
	docker plugin push $(REPO):$(TAG)-$(1)
	docker plugin rm $(REPO):$(TAG)-$(1)
endef

# Build and push plugin for multiple architectures
publish: clean
	$(call publish-arch,amd64)
	$(call publish-arch,arm64)
	$(LABEL) Published $(REPO):{$(TAG)-amd64,$(TAG)-arm64} ✅
