PROJECT_ROOT := $(abspath $(CURDIR))
BUILD_DIR    := $(PROJECT_ROOT)/build
NUM_CORES    := $(shell getconf _NPROCESSORS_ONLN 2>/dev/null || echo 2)

# 1. Detect Operating System and Architecture
OS       := $(shell uname -s)
ARCH     := $(shell uname -m)

# 2. Configure Platform-Specific Variables
ifeq ($(OS),Darwin)
    # macOS Configuration
    ifeq ($(ARCH),arm64)
        OPENSSL_TARGET := darwin64-arm64-cc
    else
        OPENSSL_TARGET := darwin64-x86_64-cc
    endif
    OPENSSL_SYS_LIBS := -lpthread
else
    # Linux Configuration
    ifeq ($(ARCH),x86_64)
        OPENSSL_TARGET := linux-x86_64
    else ifeq ($(ARCH),aarch64)
        OPENSSL_TARGET := linux-aarch64
    else
        OPENSSL_TARGET := linux-generic64
    endif
    OPENSSL_SYS_LIBS := -lrt -lpthread -ldl
endif

# The main targets: builds cpython and then creates the portable tarball
all: portable

# 3. Build Static OpenSSL
$(BUILD_DIR)/openssl: openssl/VERSION.dat
	mkdir -p $(BUILD_DIR)/openssl
	cd openssl && \
		./Configure $(OPENSSL_TARGET) no-shared -fPIC --prefix="$(BUILD_DIR)/openssl" && \
		$(MAKE) -j$(NUM_CORES) && \
		$(MAKE) install_sw

# 4. Build Relocatable CPython linked against static OpenSSL
$(BUILD_DIR)/cpython: ./cpython/Include/patchlevel.h $(BUILD_DIR)/openssl
	mkdir -p $(BUILD_DIR)/cpython
	cd cpython && \
		./configure --enable-optimizations \
			--prefix="$(BUILD_DIR)/cpython" \
			--with-lto=full \
			--with-openssl="$(BUILD_DIR)/openssl" \
			OPENSSL_LDFLAGS="-L$(BUILD_DIR)/openssl/lib" \
			OPENSSL_LIBS="-lssl -lcrypto $(OPENSSL_SYS_LIBS)" \
			CPPFLAGS="-I$(BUILD_DIR)/openssl/include" && \
		$(MAKE) -j$(NUM_CORES) && \
		$(MAKE) install

# 5. Pack everything into a relocatable, portable tarball
portable: $(BUILD_DIR)/cpython
	@echo "Packaging portable CPython assembly..."
	tar -czvf $(PROJECT_ROOT)/cpython-portable.tar.gz -C $(BUILD_DIR)/cpython .
	@echo "Successfully created: $(PROJECT_ROOT)/cpython-portable.tar.gz"

clean:
	rm -rf $(BUILD_DIR)
	rm -f $(PROJECT_ROOT)/cpython-portable.tar.gz

.PHONY: all portable clean
