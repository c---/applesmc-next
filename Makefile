# SPDX-License-Identifier: GPL-2.0-or-later

obj-y      := applesmc/
KVER       ?= $(shell uname -r)
KBASE      ?= /lib/modules/$(KVER)
KBUILD_DIR ?= $(KBASE)/build

all:
	$(MAKE) -C $(KBUILD_DIR) M=$(CURDIR) modules

clean:
	$(MAKE) -C applesmc clean
	rm -f modules.order Module.symvers .*.cmd .*.o *.o *.a

.PHONY: all clean
