PANDOC_TOOLS_ROOT ?= ../pandoc-tools
PANDOC_TOOLS_VERSION := 0.3.0
PANDOC_TOOLS_FOUND := $(shell cat $(PANDOC_TOOLS_ROOT)/VERSION 2>/dev/null)

ifneq ($(PANDOC_TOOLS_FOUND),$(PANDOC_TOOLS_VERSION))
$(error pandoc-tools $(PANDOC_TOOLS_VERSION) is required in $(PANDOC_TOOLS_ROOT) (found: $(or $(PANDOC_TOOLS_FOUND),none)); clone it there at tag v$(PANDOC_TOOLS_VERSION), or set PANDOC_TOOLS_ROOT to its folder)
endif

include meta.mk
export NAME REPOSITORY_URL RUST_VERSION VERSION

CSS := $(PANDOC_TOOLS_ROOT)/css/default.css
FILTER_DIR := $(PANDOC_TOOLS_ROOT)/filters
TEMPLATE_DIR := $(PANDOC_TOOLS_ROOT)/templates

.DELETE_ON_ERROR:

.PHONY: all
all: build

.PHONY: build
build: check docs

.PHONY: check
check: check-cargo check-cargo-toml check-jq check-pandoc

.PHONY: check-cargo
check-cargo:
	@command -v cargo >/dev/null 2>&1 || \
		{ echo "Error: 'cargo' is not installed or not in PATH." >&2; exit 1; }

.PHONY: check-cargo-toml
check-cargo-toml: Cargo.toml | check-cargo check-jq
	@set -eu; \
	JSON=$$(cargo metadata --format-version 1 --no-deps); \
	FOUND_NAME=$$(printf '%s' "$$JSON" | jq -er '.packages[0].name'); \
	FOUND_REPOSITORY_URL=$$(printf '%s' "$$JSON" | jq -er '.packages[0].repository'); \
	FOUND_VERSION=$$(printf '%s' "$$JSON" | jq -er '.packages[0].version'); \
	FOUND_RUST_VERSION=$$(printf '%s' "$$JSON" | jq -r '.packages[0].rust_version // empty'); \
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

.PHONY: clean
clean:
	$(RM) -fr docs/build

.PHONY: docs
docs: \
	docs/build/$(NAME).html \
	docs/build/$(NAME).md

docs/build/$(NAME).html: \
	Makefile \
	meta.mk \
	$(wildcard $(FILTER_DIR)/*) \
	$(wildcard $(TEMPLATE_DIR)/*) \
	$(CSS) \
	docs/src/$(NAME).md | check-pandoc
	@mkdir -p $(@D)
	pandoc \
		--css $(CSS) \
		--embed-resources \
		--from gfm \
		--lua-filter=$(FILTER_DIR)/replace.lua \
		--lua-filter=$(FILTER_DIR)/toc.lua \
		--metadata name=$(NAME) \
		--metadata repository-url=$(REPOSITORY_URL) \
		--metadata rust-version=$(RUST_VERSION) \
		--metadata version=$(VERSION) \
		--output $@ \
		--template $(TEMPLATE_DIR)/default.html \
		--to html \
		--wrap none \
		docs/src/$(NAME).md

docs/build/$(NAME).md: \
	Makefile \
	meta.mk \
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
