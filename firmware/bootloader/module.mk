bootloader_SRCS := \
	bootloader/test/bootloader_test.cpp \
	bootloader/test/protocol_test.cpp \
	bootloader/test/mocks.cpp \
	bootloader/mcu/bootloader.cpp \
	bootloader/protocol.cpp \
	$(HOST_TEST_SUPPORT_SRCS)
bootloader_TEST := bootloader_test
