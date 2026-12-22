PANDOC_TOOLS_ROOT ?= ../pandoc-tools
PANDOC_TOOLS_VERSION := 0.3.0
PANDOC_TOOLS_FOUND := $(shell cat $(PANDOC_TOOLS_ROOT)/VERSION 2>/dev/null)

ifneq ($(PANDOC_TOOLS_FOUND),$(PANDOC_TOOLS_VERSION))
$(error pandoc-tools $(PANDOC_TOOLS_VERSION) is required in $(PANDOC_TOOLS_ROOT) (found: $(or $(PANDOC_TOOLS_FOUND),none)); clone it there at tag v$(PANDOC_TOOLS_VERSION), or set PANDOC_TOOLS_ROOT to its folder)
endif

include meta.mk
export NAME REF REPOSITORY_URL RUST_VERSION VERSION

export COPYFILE_DISABLE=1

FIND_EXCLUDES  := \
	\( \
		-name '.DS_Store' -o \
		-name '.Spotlight-*' -o \
		-name '.Trashes' -o \
		-name '._*' \
	\) \
	-prune -o \
	-type f \
	-print

RSYNC_EXCLUDES := \
	--exclude '.DS_Store' \
	--exclude '.Spotlight-*' \
	--exclude '.Trashes' \
	--exclude '._*'

RSYNC := rsync -a --delete --delete-excluded $(RSYNC_EXCLUDES)

SHA256SUM := $(shell command -v sha256sum >/dev/null 2>&1 && printf '%s' 'sha256sum' || printf '%s' 'shasum -a 256')

TAR := tar \
	--format=ustar \
	--group=0 \
	--no-acls --no-mac-metadata --no-xattrs \
	--numeric-owner \
	--options gzip:!timestamp,gzip:compression-level=9 \
	--owner=0 \
	-czf

ZIP := zip -X

ZERO_TIMESTAMP := 197001010000

CSS := $(PANDOC_TOOLS_ROOT)/css/default.css
FILTER_DIR := $(PANDOC_TOOLS_ROOT)/filters
TEMPLATE_DIR := $(PANDOC_TOOLS_ROOT)/templates

.DELETE_ON_ERROR:

.PHONY: all
all: build

.PHONY: build
build: check dist docs

.PHONY: check
check: check-cargo-toml check-jq check-pandoc check-python check-rsync

.PHONY: check-cargo-toml
check-cargo-toml: Cargo.toml toml-to-json.py | check-jq check-python
	@set -eu; \
	JSON=$$(python3 toml-to-json.py Cargo.toml); \
	FOUND_NAME=$$(printf '%s' "$$JSON" | jq -er '.package.name'); \
	FOUND_REPOSITORY_URL=$$(printf '%s' "$$JSON" | jq -er '.package.repository'); \
	FOUND_VERSION=$$(printf '%s' "$$JSON" | jq -er '.package.version'); \
	FOUND_RUST_VERSION=$$(printf '%s' "$$JSON" | jq -r '.package["rust-version"] // empty'); \
	if [ "$$FOUND_NAME" != "$$NAME" ]; then \
		echo "Error: package.name mismatch: expected='$$NAME' found='$$FOUND_NAME'" >&2; \
		exit 1; \
	fi; \
	if [ "$$FOUND_REPOSITORY_URL" != "$$REPOSITORY_URL" ]; then \
		echo "Error: package.repository mismatch: expected='$$REPOSITORY_URL' found='$$FOUND_REPOSITORY_URL'" >&2; \
		exit 1; \
	fi; \
	if [ "$$FOUND_RUST_VERSION" != "$$RUST_VERSION" ]; then \
		echo "Error: package.rust-version mismatch: expected='$$RUST_VERSION' found='$$FOUND_RUST_VERSION'" >&2; \
		exit 1; \
	fi; \
	if [ "$$FOUND_VERSION" != "$$VERSION" ]; then \
		echo "Error: package.version mismatch: expected='$$VERSION' found='$$FOUND_VERSION'" >&2; \
		exit 1; \
	fi;

.PHONY: check-jq
check-jq:
	@command -v jq >/dev/null 2>&1 || \
		{ echo "Error: 'jq' is not installed or not in PATH." >&2; exit 1; }

.PHONY: check-pandoc
check-pandoc:
	@command -v pandoc >/dev/null 2>&1 || \
		{ echo "Error: 'pandoc' is not installed or not in PATH." >&2; exit 1; }

.PHONY: check-python
check-python:
	@command -v python3 >/dev/null 2>&1 || \
		{ echo "Error: 'python3' is not installed or not in PATH." >&2; exit 1; }
	@python3 -c 'import sys; exit(0 if sys.version_info >= (3,11) else 1)' || \
		{ echo "Error: Python 3.11 or higher is required." >&2; exit 1; }

.PHONY: check-rsync
check-rsync:
	@command -v rsync >/dev/null 2>&1 || \
		{ echo "Error: 'rsync' is not installed or not in PATH." >&2; exit 1; }

.PHONY: clean
clean:
	$(RM) -f README.md
	$(RM) -fr dist docs/build

.PHONY: dist
dist: \
	dist/$(NAME)-$(VERSION)-docs.tar.gz \
	dist/$(NAME)-$(VERSION)-docs.zip \
	dist/$(NAME)-$(VERSION)-examples.tar.gz \
	dist/$(NAME)-$(VERSION)-examples.zip \
	dist/$(NAME)-$(VERSION)-resources.tar.gz \
	dist/$(NAME)-$(VERSION)-resources.zip

dist/$(NAME)-$(VERSION)-docs.tar.gz: dist/.stamps/docs.sha256
	@mkdir -p $(@D)
	cd dist && find docs $(FIND_EXCLUDES) | LC_ALL=C sort | $(TAR) $(abspath $@) -T -

dist/$(NAME)-$(VERSION)-docs.zip: dist/.stamps/docs.sha256
	@mkdir -p $(@D)
	cd dist && find docs $(FIND_EXCLUDES) | LC_ALL=C sort | $(ZIP) -@ $(abspath $@)

dist/$(NAME)-$(VERSION)-examples.tar.gz: dist/.stamps/examples.sha256
	@mkdir -p $(@D)
	cd dist && find examples $(FIND_EXCLUDES) | LC_ALL=C sort | $(TAR) $(abspath $@) -T -

dist/$(NAME)-$(VERSION)-examples.zip: dist/.stamps/examples.sha256
	@mkdir -p $(@D)
	cd dist && find examples $(FIND_EXCLUDES) | LC_ALL=C sort | $(ZIP) -@ $(abspath $@)

dist/$(NAME)-$(VERSION)-resources.tar.gz: dist/.stamps/resources.sha256
	@mkdir -p $(@D)
	cd dist && find resources $(FIND_EXCLUDES) | LC_ALL=C sort | $(TAR) $(abspath $@) -T -

dist/$(NAME)-$(VERSION)-resources.zip: dist/.stamps/resources.sha256
	@mkdir -p $(@D)
	cd dist && find resources $(FIND_EXCLUDES) | LC_ALL=C sort | $(ZIP) -@ $(abspath $@)

.PHONY: dist-docs
dist-docs: dist/.stamps/docs.sha256

dist/.stamps/docs.sha256: \
	$(wildcard $(FILTER_DIR)/*) \
	$(wildcard $(TEMPLATE_DIR)/*) \
	$(CSS) \
	docs/src/$(NAME).md | check-pandoc
	@mkdir -p $(@D)
	@mkdir -p dist/docs/
	pandoc \
		--css $(CSS) \
		--embed-resources \
		--from gfm \
		--lua-filter=$(FILTER_DIR)/process-github-links.lua \
		--lua-filter=$(FILTER_DIR)/replace.lua \
		--lua-filter=$(FILTER_DIR)/toc.lua \
		--metadata filter_process_github_links.ref=$(REF) \
		--metadata filter_process_github_links.repo=$(NAME) \
		--metadata name=$(NAME) \
		--metadata repository-url=$(REPOSITORY_URL) \
		--metadata rust-version=$(RUST_VERSION) \
		--metadata version=$(VERSION) \
		--output dist/docs/$(NAME)-$(VERSION).html \
		--template $(TEMPLATE_DIR)/default.html \
		--to html \
		--wrap none \
		docs/src/$(NAME).md
	find dist/docs -type d -exec chmod 755 {} +
	find dist/docs -type f -exec chmod 644 {} +
	TZ=UTC find dist/docs -exec touch -t $(ZERO_TIMESTAMP) {} +
	HASH=$$(cd dist && \
		find docs -type f -print0 \
		| xargs -0 $(SHA256SUM) \
		| LC_ALL=C sort \
		| $(SHA256SUM) \
		| awk '{print $$1}') ; \
	NEW=$$(mktemp); printf '%s\n' "$$HASH" > "$$NEW"; \
	if [ -f $@ ] && cmp -s "$$NEW" $@; then rm -f "$$NEW"; else mv -f "$$NEW" $@; fi

.PHONY: dist-examples
dist-examples: dist/.stamps/examples.sha256

dist/.stamps/examples.sha256: | check-rsync
	@mkdir -p $(@D)
	@mkdir -p dist/examples/
	$(RSYNC) examples/ dist/examples/
	find dist/examples -type d -exec chmod 755 {} +
	find dist/examples -type f -exec chmod 644 {} +
	TZ=UTC find dist/examples -exec touch -t $(ZERO_TIMESTAMP) {} +
	HASH=$$(cd dist && \
		find examples -type f -print0 \
		| xargs -0 $(SHA256SUM) \
		| LC_ALL=C sort \
		| $(SHA256SUM) \
		| awk '{print $$1}') ; \
	NEW=$$(mktemp); printf '%s\n' "$$HASH" > "$$NEW"; \
	if [ -f $@ ] && cmp -s "$$NEW" $@; then rm -f "$$NEW"; else mv -f "$$NEW" $@; fi

.PHONY: dist-resources
dist-resources: dist/.stamps/resources.sha256

dist/.stamps/resources.sha256: | check-rsync
	@mkdir -p $(@D)
	@mkdir -p dist/resources/
	$(RSYNC) resources/ dist/resources/
	find dist/resources -type d -exec chmod 755 {} +
	find dist/resources -type f -exec chmod 644 {} +
	TZ=UTC find dist/resources -exec touch -t $(ZERO_TIMESTAMP) {} +
	HASH=$$(cd dist && \
		find resources -type f -print0 \
		| xargs -0 $(SHA256SUM) \
		| LC_ALL=C sort \
		| $(SHA256SUM) \
		| awk '{print $$1}') ; \
	NEW=$$(mktemp); printf '%s\n' "$$HASH" > "$$NEW"; \
	if [ -f $@ ] && cmp -s "$$NEW" $@; then rm -f "$$NEW"; else mv -f "$$NEW" $@; fi

.PHONY: docs
docs: \
	dist-docs \
	docs/build/$(NAME).md \
	README.md

docs/build/$(NAME).md: \
	$(wildcard $(FILTER_DIR)/*) \
	docs/src/$(NAME).md | check-pandoc
	@mkdir -p $(@D)
	pandoc \
		--from gfm \
		--lua-filter=$(FILTER_DIR)/replace.lua \
		--lua-filter=$(FILTER_DIR)/toc.lua \
		--metadata name=$(NAME) \
		--metadata repository-url=$(REPOSITORY_URL) \
		--metadata rust-version=$(RUST_VERSION) \
		--metadata version=$(VERSION) \
		--output $@ \
		--to gfm \
		--wrap none \
		docs/src/$(NAME).md

README.md: \
	$(wildcard $(FILTER_DIR)/*) \
	docs/src/README.md | check-pandoc
	pandoc \
		--from gfm \
		--lua-filter=$(FILTER_DIR)/replace.lua \
		--lua-filter=$(FILTER_DIR)/toc.lua \
		--metadata name=$(NAME) \
		--metadata repository-url=$(REPOSITORY_URL) \
		--metadata rust-version=$(RUST_VERSION) \
		--metadata version=$(VERSION) \
		--output $@ \
		--to gfm \
		--wrap none \
		docs/src/README.md

.PHONY: set-permissions
set-permissions:
	find . -type d -exec chmod 755 {} +
	find . -type f -exec chmod 644 {} +

.PHONY: set-timestamps
set-timestamps:
	find . -path './.git' -prune -o -path './dist' -prune -o -exec touch {} +

.PHONY: clean-resources
clean-resources:
	$(RM) -fr resources

.PHONY: collect-resources
collect-resources: \
	resources/charfreq-dfko/1-grams-uc.tsv \
	resources/charfreq-dfko/1-grams.tsv \
	resources/charfreq-google/1-grams-uc.tsv \
	resources/charfreq-google/2-grams-uc.tsv \
	resources/charfreq-google/3-grams-uc.tsv \
	resources/charfreq-linux/1-grams-uc.tsv \
	resources/charfreq-linux/1-grams.tsv \
	resources/charfreq-linux/2-grams-uc.tsv \
	resources/charfreq-linux/2-grams.tsv \
	resources/charfreq-linux/3-grams-uc.tsv \
	resources/charfreq-shakespeare/1-grams-uc.tsv \
	resources/charfreq-shakespeare/1-grams.tsv \
	resources/charfreq-shakespeare/2-grams-uc.tsv \
	resources/charfreq-shakespeare/2-grams.tsv \
	resources/charfreq-shakespeare/3-grams-uc.tsv \
	resources/charfreq-shakespeare/3-grams.tsv

resources/charfreq-dfko/%-grams.tsv: ../charfreq-dfko/output/%-grams.tsv
	@mkdir -p $(@D)
	cp $< $@

resources/charfreq-dfko/%-grams-uc.tsv: ../charfreq-dfko/output/%-grams-uc.tsv
	@mkdir -p $(@D)
	cp $< $@

resources/charfreq-google/%-grams-uc.tsv: ../charfreq-google/output/%-grams-uc.tsv
	@mkdir -p $(@D)
	cp $< $@

resources/charfreq-linux/%-grams.tsv: ../charfreq-linux/output/%-grams.tsv
	@mkdir -p $(@D)
	cp $< $@

resources/charfreq-linux/%-grams-uc.tsv: ../charfreq-linux/output/%-grams-uc.tsv
	@mkdir -p $(@D)
	cp $< $@

resources/charfreq-shakespeare/%-grams.tsv: ../charfreq-shakespeare/output/%-grams.tsv
	@mkdir -p $(@D)
	cp $< $@

resources/charfreq-shakespeare/%-grams-uc.tsv: ../charfreq-shakespeare/output/%-grams-uc.tsv
	@mkdir -p $(@D)
	cp $< $@
