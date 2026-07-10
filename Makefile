PROJECT_ROOT := $(abspath $(CURDIR))
BUILD_DIR    := $(PROJECT_ROOT)/build
NUM_CORES    := $(shell getconf _NPROCESSORS_ONLN 2>/dev/null || echo 2)

all: $(BUILD_DIR)/openssl $(BUILD_DIR)/cpython

$(BUILD_DIR)/openssl: openssl/VERSION.dat
	cd openssl &&                                                              \
		./Configure no-shared -fPIC --prefix="$(BUILD_DIR)/openssl" -static && \
		$(MAKE) -j$(NUM_CORES) && $(MAKE) install

$(BUILD_DIR)/cpython: ./cpython/Include/patchlevel.h
	cd cpython &&                                                                                \
		./configure --enable-optimizations --prefix="$(BUILD_DIR)/cpython"                       \
		--with-openssl="$(BUILD_DIR)/openssl"                                                    \
		OPENSSL_LDFLAGS="$(BUILD_DIR)/openssl/lib/libssl.a $(BUILD_DIR)/openssl/lib/libcrypto.a" \
		OPENSSL_LIBS="-lrt -lpthread -ldl" &&                                                    \
		$(MAKE) -j$(NUM_CORES) && $(MAKE) install
