# still-loading-core: included by a game's Makefile, after its own SRCS:
#   include lib/still-loading-core/still-loading-core.mk
#   $(TARGET): $(SRCS) $(STILL_LOADING_CORE_SRCS)
#   	$(ASM) $(STILL_LOADING_CORE_FLAGS) ...
# The flags let core/rules.asm and core/screens.asm find the files that they pull in.
STILL_LOADING_CORE_DIR  ?= lib/still-loading-core
STILL_LOADING_CORE_SRCS := $(wildcard $(STILL_LOADING_CORE_DIR)/core/*.asm $(STILL_LOADING_CORE_DIR)/core/*/*.asm)
STILL_LOADING_CORE_FLAGS := -I $(STILL_LOADING_CORE_DIR)
