# SPDX-License-Identifier: GPL-3.0-or-later
CC ?= cc
BYTE_OBJECT = build/bytes.o
MODULE_FLAGS = -ffreestanding -fno-builtin -fno-stack-protector -fno-tree-loop-distribute-patterns -mno-red-zone -mgeneral-regs-only -fcf-protection=none -U_FORTIFY_SOURCE -D_FORTIFY_SOURCE=0 -nostdlib -Wl,-Bsymbolic,-z,defs,-z,noexecstack,-z,relro,-z,now,-z,nopack-relative-relocs,-z,max-page-size=4096
ifneq ($(findstring -fsanitize=,$(CFLAGS)),)
BYTE_OBJECT =
MODULE_FLAGS = -Wl,-z,defs
endif
CFLAGS ?= -O2 -march=x86-64 -mtune=generic
COMMON_INCLUDE ?= Libraries/include
BASE = -std=c11 -Wall -Wextra -Werror -I$(COMMON_INCLUDE)
SRC = native/filesystems/sysv/sysv.c
.PHONY: all check clean
all: build/SYSV.so
build/SYSV.so: $(SRC) Makefile $(BYTE_OBJECT)
	mkdir -p build
	$(CC) $(BASE) $(CFLAGS) -fPIC -fvisibility=hidden -shared $(MODULE_FLAGS) -o $@ $< $(BYTE_OBJECT)
ifeq ($(findstring -fsanitize=,$(CFLAGS)),)
	bash tests/check-single-driver.sh $@
endif
build/test_sco_multilist: tests/sco_multilist.c Makefile
	mkdir -p build
	$(CC) $(BASE) $(CFLAGS) -o $@ $< -ldl
check: all build/qualify_sysv build/test_sco_multilist
	build/qualify_sysv ./build/SYSV.so --check
	build/qualify_sysv ./build/SYSV.so --firmware
	build/test_sco_multilist ./build/SYSV.so
clean:
	rm -rf build

.PHONY: qualify-new stress-new concurrent-new
build/qualify_sysv: tests/qualify_sysv.c Makefile
	mkdir -p build
	$(CC) $(BASE) $(CFLAGS) -o $@ $< -ldl -pthread
qualify-new: all build/qualify_sysv
	build/qualify_sysv ./build/SYSV.so --check
stress-new: all build/qualify_sysv
	build/qualify_sysv ./build/SYSV.so --stress
concurrent-new: all build/qualify_sysv
	build/qualify_sysv ./build/SYSV.so --concurrent

# The compiler may emit block copies after whole-program optimisation.
build/bytes.o: native/bytes.c Makefile
	mkdir -p build
	$(CC) $(BASE) $(CFLAGS) -fno-lto -fPIC -fvisibility=hidden -ffreestanding -fno-builtin -fno-stack-protector -fno-tree-loop-distribute-patterns -mno-red-zone -mgeneral-regs-only -fcf-protection=none -U_FORTIFY_SOURCE -D_FORTIFY_SOURCE=0 -c $< -o $@
