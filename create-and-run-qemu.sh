#!/bin/bash
set -e

echo "Starting QEMU image creation..."

# Define versions and a working directory
BUSYBOX_VERSION="1.36.1"
KERNEL_VERSION="6.9.12"
WORKDIR="$(pwd)/qemu-build_test"

install_dependencies() {
    if [ ! -f /usr/bin/qemu-system-x86_64 ]; then
        echo "Installing prerequisites..."
        sudo apt update
        sudo apt install -y build-essential flex bison qemu-system-x86 libssl-dev git ncurses-dev
    else
	echo "prerequisites already installed."    

     fi
}

build_busybox() {
    # Check if the BusyBox build directory exists. If not, download and build.
    if [ ! -d busybox-${BUSYBOX_VERSION} ]; then
        echo "Building BusyBox..."
        wget "https://busybox.net/downloads/busybox-${BUSYBOX_VERSION}.tar.bz2"
        tar xjf "busybox-${BUSYBOX_VERSION}.tar.bz2"
        cd "busybox-${BUSYBOX_VERSION}"
        make defconfig
        sed -i 's/# CONFIG_STATIC is not set/CONFIG_STATIC=y/' .config
        make -j$(nproc)
        make install
        cd ..
    else
        echo "BusyBox source already exists. Skipping build."
    fi
}

create_initramfs() {
    # Check if the final compressed archive exists. If not, create the filesystem.
    if [ ! -f initramfs.cpio.gz ]; then
        echo "Creating initramfs..."
        mkdir -p initramfs/{bin,dev,proc,sys}
        cp -a busybox-${BUSYBOX_VERSION}/_install/* initramfs/

        cat > initramfs/init << 'EOF'
#!/bin/sh
mount -t proc none /proc
mount -t sysfs none /sys
echo "hello world"
exec /bin/sh
EOF

        chmod +x initramfs/init
        (cd initramfs && find . -print0 | cpio --null -ov --format=newc | gzip -9 > ../initramfs.cpio.gz)
    else
        echo "initramfs.cpio.gz already exists. Skipping creation."
    fi
}

build_kernel() {
    # Check if the kernel build artifact exists. If not, clone and build.
    if [ ! -f linux/arch/x86_64/boot/bzImage ]; then
        echo "Building the Linux kernel..."
        git clone https://github.com/torvalds/linux.git
        cd linux
        make x86_64_defconfig
        make -j$(nproc)
        cd ..
    else
        echo "Kernel bzImage already exists. Skipping build."
    fi
}

run_qemu() {
    echo "Running QEMU..."
    qemu-system-x86_64 \
        -kernel linux/arch/x86_64/boot/bzImage \
        -initrd initramfs.cpio.gz \
        -nographic \
        -append "console=ttyS0"
}

# ----------------------------------- Main execution flow ---------------------

install_dependencies
mkdir -p "$WORKDIR"
cd "$WORKDIR"

build_busybox
create_initramfs
build_kernel
run_qemu

echo "QEMU has finished."