# Bootable Linux Image via QEMU

This project provides a shell script (`create-and-run-qemu.sh`) that builds a minimal initramfs with BusyBox and boots it inside QEMU. The system prints **"hello world"** on startup and then provides a BusyBox shell without requiring any login.

## Usage

1. Make the script executable:

   ```bash
   chmod +x create-and-run-qemu.sh
   ```

2. Run the script:

   ```bash
   ./create-and-run-qemu.sh
   ```

3. On success, you will see `hello world` printed in the QEMU console, followed by a BusyBox shell prompt.