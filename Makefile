config ?= release

PACKAGE := github_rest_api
GET_DEPENDENCIES_WITH := corral fetch
CLEAN_DEPENDENCIES_WITH := corral clean
COMPILE_WITH := corral run -- ponyc
BUILD_DOCS_WITH := corral run -- pony-doc
LINT_WITH := corral run -- pony-lint

BUILD_DIR ?= build/$(config)
SRC_DIR := $(PACKAGE)
EXAMPLES_DIR := examples
tests_binary := $(BUILD_DIR)/$(PACKAGE)
docs_dir := build/$(PACKAGE)-docs

ifdef config
  ifeq (,$(filter $(config),debug release))
    $(error Unknown configuration "$(config)")
  endif
endif

ifeq ($(config),release)
	PONYC = $(COMPILE_WITH)
else
	PONYC = $(COMPILE_WITH) --debug
endif

ifeq (,$(filter $(MAKECMDGOALS),clean docs lint realclean TAGS))
  ifeq ($(ssl), 3.0.x)
    SSL = -Dopenssl_3.0.x
  else ifeq ($(ssl), 1.1.x)
    SSL = -Dopenssl_1.1.x
  else ifeq ($(ssl), libressl)
    SSL = -Dlibressl
  else
    $(error Unknown SSL version "$(ssl)". Must set using 'ssl=FOO')
  endif
endif

PONYC := $(PONYC) $(SSL)

SOURCE_FILES := $(shell find $(SRC_DIR) -name "*.pony")
EXAMPLES := $(notdir $(shell find $(EXAMPLES_DIR)/* -maxdepth 0 ! -name build -type d))
EXAMPLES_SOURCE_FILES := $(shell find $(EXAMPLES_DIR) -name "*.pony")
EXAMPLES_BINARIES := $(addprefix $(BUILD_DIR)/,$(EXAMPLES))
LINT_PACKAGES := $(sort \
  $(patsubst %/,%,$(dir $(SOURCE_FILES) $(EXAMPLES_SOURCE_FILES))))

mkfile_path := $(dir $(abspath $(lastword $(MAKEFILE_LIST))))
PARALLEL := $(shell n=$$(nproc); echo $$(( n < 4 ? n : 4 )))

test: unit-tests examples

unit-tests: $(tests_binary)
	$^ --exclude=integration --sequential --shuffle

integration-tests: $(tests_binary)
	$^ --only=integration --sequential

test-one: $(tests_binary)
	$^ --only="$(t)"

$(tests_binary): $(SOURCE_FILES) | $(BUILD_DIR) fetch
	$(PONYC) -o $(BUILD_DIR) $(SRC_DIR)

examples: | fetch
	@$(MAKE) -j$(PARALLEL) _build_examples GET_DEPENDENCIES_WITH=true

fetch:
	$(GET_DEPENDENCIES_WITH)

_build_examples: $(EXAMPLES_BINARIES)

$(EXAMPLES_BINARIES): $(BUILD_DIR)/%: $(SOURCE_FILES) $(EXAMPLES_SOURCE_FILES) \
		$(EXAMPLES_DIR)/example.mk $(EXAMPLES_DIR)/%/Makefile | $(BUILD_DIR)
	BUILD_DIR=$(mkfile_path)$(BUILD_DIR) $(MAKE) -C $(EXAMPLES_DIR)/$*

# Lint each package in its own pony-lint invocation. Linting every package
# in a single `pony-lint .` process retains memory across packages until it
# exhausts memory, and pony-lint also skips nested packages such as
# github_rest_api/request (ponylang/ponyc#7139).
lint:
	$(GET_DEPENDENCIES_WITH)
	@test -n "$(LINT_PACKAGES)" || { \
		echo "No Pony packages found to lint" >&2; exit 1; \
	}
	@failed=""; \
	for pkg in $(LINT_PACKAGES); do \
		echo "Linting $$pkg"; \
		$(LINT_WITH) "$$pkg" || failed="$$failed $$pkg"; \
	done; \
	if [ -n "$$failed" ]; then \
		echo "Lint failed for:$$failed" >&2; \
		exit 1; \
	fi

clean:
	$(CLEAN_DEPENDENCIES_WITH)
	rm -rf $(BUILD_DIR)

$(docs_dir): $(SOURCE_FILES)
	rm -rf $(docs_dir)
	$(GET_DEPENDENCIES_WITH)
	$(BUILD_DOCS_WITH) --output build $(SRC_DIR)

docs: $(docs_dir)

TAGS:
	ctags --recurse=yes $(SRC_DIR)

all: test

$(BUILD_DIR):
	mkdir -p $(BUILD_DIR)

.PHONY: all examples _build_examples clean fetch integration-tests lint TAGS \
	test test-one
