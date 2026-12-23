# SPDX-License-Identifier: GPL-2.0-or-later

obj-m      += applesmc.o
KVER       ?= $(shell uname -r)
KBASE      ?= /lib/modules/$(KVER)
KBUILD_DIR ?= $(KBASE)/build

all:
	$(MAKE) -C $(KBUILD_DIR) M=$(CURDIR) modules

clean:
	rm -f *.ko *.o .*.o *.a .*.cmd applesmc.mod* modules.order Module.symvers

srcinstall:
	install -Dm644 Makefile $(TARGET)/Makefile
	install -Dm644 applesmc.c $(TARGET)/applesmc.c

.PHONY: all clean srcinstall
