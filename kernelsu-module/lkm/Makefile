MODULE_NAME := samsung_hid_fix
obj-m += $(MODULE_NAME).o

ccflags-y += -Wno-declaration-after-statement

ifneq ($(KERNELRELEASE),)
# Invoked by Kbuild.
else
KDIR ?=
MDIR := $(realpath $(dir $(abspath $(lastword $(MAKEFILE_LIST)))))
KMI := $(notdir $(patsubst %/,%,$(KDIR)))

ifeq ($(KMI),android17-6.18)
KBUILD_ARGS := M=$(MDIR) MO=$(MDIR)
else
KBUILD_ARGS := M=$(MDIR)
endif

.PHONY: all clean
all:
	@if [ -z "$(KDIR)" ]; then echo "Usage: make KDIR=/path/to/ddk-or-kernel-build [CC=clang LLVM=1]"; exit 2; fi
	$(MAKE) -C "$(KDIR)" $(KBUILD_ARGS) modules

clean:
	@if [ -n "$(KDIR)" ]; then $(MAKE) -C "$(KDIR)" $(KBUILD_ARGS) clean; else rm -f *.o *.ko *.mod *.mod.c *.order *.symvers .*.cmd; fi
endif
