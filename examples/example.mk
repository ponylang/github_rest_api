# Include from an example's Makefile. Paths and the binary name are relative
# to the example's directory.

GET_DEPENDENCIES_WITH := corral fetch
COMPILE_WITH := corral run -- ponyc

# Set config=debug to build with --debug.
config ?= release

ifeq (,$(filter $(config),debug release))
  $(error Unknown configuration "$(config)")
endif

# The root Makefile sets BUILD_DIR in the environment, which does not
# override `:=`.
BUILD_DIR ?= build/$(config)
SRC_DIR := .
BINARY_NAME := $(notdir $(CURDIR))
LIB_SRC := ../../github_rest_api/

ifeq ($(config),debug)
  PONYC = $(COMPILE_WITH) --debug
else
  PONYC = $(COMPILE_WITH)
endif

ifeq (,$(filter $(MAKECMDGOALS),clean))
  ifeq ($(ssl), 3.0.x)
    SSL = -Dopenssl_3.0.x
  else ifeq ($(ssl), 1.1.x)
    SSL = -Dopenssl_1.1.x
  else ifeq ($(ssl), libressl)
    SSL = -Dlibressl
  else ifeq ($(ssl), 0.9.0)
    SSL = -Dopenssl_0.9.0
  else
    $(error Unknown SSL version "$(ssl)". Must set using 'ssl=FOO')
  endif
endif

PONYC := $(PONYC) $(SSL)

SOURCE_FILES := $(shell find $(LIB_SRC) $(SRC_DIR) -name "*.pony")

$(BUILD_DIR)/$(BINARY_NAME): $(SOURCE_FILES) Makefile ../example.mk \
		| $(BUILD_DIR)
	$(GET_DEPENDENCIES_WITH)
	$(PONYC) -o $(BUILD_DIR) -b $(BINARY_NAME) $(SRC_DIR)

clean:
	rm -rf $(BUILD_DIR)

$(BUILD_DIR):
	mkdir -p $(BUILD_DIR)

.PHONY: clean
