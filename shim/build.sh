#!/bin/bash
# Build the shim and wrap it in a boot.img.
# Verify the header fields/offsets against the stock OnePlus 6T boot.img before flashing.
set -euo pipefail
cd "$(dirname "$0")"

MKBOOTIMG=${MKBOOTIMG:-mkbootimg}
# fajita2 = SDM845 v2.1 (the revision this phone reports); fajita0 is v2.
DTB=${DTB:-../dtb/boot_unpacked/fajita2.dtb}
# 2 (default): header v2 with a real dtb section. 1: the stock fajita layout,
# header v1 with the DTB appended to the kernel blob (no dtb section), which
# the SDM845 ABL is known to accept.
HDR=${SHIM_HDR:-2}
OUT=${OUTDIR:-out}
CC=aarch64-linux-gnu-gcc
OBJCOPY=aarch64-linux-gnu-objcopy
# SELFTEST=1: paint the framebuffer and stop; do not load XNU or probe UFS.
SELFTEST_CFLAGS=${SELFTEST:+-DSHIM_SELFTEST=1}
CFLAGS="-O2 -ffreestanding -nostdlib -fno-pic -mgeneral-regs-only -mstrict-align -fno-stack-protector -Wall -Wextra $SELFTEST_CFLAGS"
mkdir -p "$OUT"
for f in start.S shim.c console.c mmu.c fdt.c loader.c ufs.c; do
	$CC $CFLAGS -c $f -o "$OUT/${f%.*}.o"
done
# The image runs wherever ABL puts it with no relocation pass: only the
# header's image_size (start.o, linked at 0) may be an absolute address.
abs=$(aarch64-linux-gnu-readelf -r "$OUT"/shim.o "$OUT"/console.o "$OUT"/mmu.o "$OUT"/fdt.o "$OUT"/loader.o "$OUT"/ufs.o | grep -c ABS64 || true)
[ "$abs" = 0 ] || { echo "error: $abs absolute relocations in C objects" >&2; exit 1; }
$CC $CFLAGS -static -T shim.ld -Wl,--build-id=none -Wl,--no-warn-rwx-segments -Wl,-N \
	"$OUT"/start.o "$OUT"/shim.o "$OUT"/console.o "$OUT"/mmu.o "$OUT"/fdt.o "$OUT"/loader.o "$OUT"/ufs.o -o "$OUT"/shim.elf
$OBJCOPY -O binary "$OUT"/shim.elf "$OUT"/Image
# ABL copies the file; pad to image_size so .bss/stacks exist as zeroed bytes.
size=$(aarch64-linux-gnu-nm "$OUT"/shim.elf | awk '$3=="_end"{print strtonum("0x"$1)}')
truncate -s "$size" "$OUT"/Image
# Ramdisk: an xnu payload (tools/mkpayload.py) if given as $1, else an empty
# newc cpio (ABL dislikes a zero-size ramdisk on some builds) -> diagnostics.
if [ -n "${1:-}" ]; then
	cp "$1" "$OUT"/ramdisk.bin
else
	(cd "$OUT" && rm -rf rd && mkdir rd && cd rd && find . | cpio -o -H newc --quiet | gzip -9 > ../ramdisk.bin)
fi
if [ "$HDR" = 1 ]; then
	# Stock layout: gzipped Image with the DTB appended right after the gzip
	# stream (both stock fajita boot images start with 1f 8b at the kernel
	# offset -> Image.gz-dtb), header v1 and no dtb section. ABL gunzips the
	# kernel and puts the DTB directly after the decompressed image, which is
	# exactly where fdt_locate() looks (_end).
	gzip -9 -n -c "$OUT"/Image > "$OUT"/Image.gz
	cat "$OUT"/Image.gz "$DTB" > "$OUT"/Image.gz-dtb
	"$MKBOOTIMG" --header_version 1 --kernel "$OUT"/Image.gz-dtb --ramdisk "$OUT"/ramdisk.bin \
		--base 0 --kernel_offset 0x8000 --ramdisk_offset 0x1000000 \
		--tags_offset 0x100 --pagesize 4096 \
		--os_version 17.0.0 --os_patch_level 2035-06 \
		--cmdline "console=null" -o "$OUT"/shim-boot.img
else
	"$MKBOOTIMG" --header_version 2 --kernel "$OUT"/Image --ramdisk "$OUT"/ramdisk.bin \
		--dtb "$DTB" --base 0 --kernel_offset 0x8000 --ramdisk_offset 0x1000000 \
		--tags_offset 0x100 --dtb_offset 0x1f00000 --pagesize 4096 \
		--os_version 17.0.0 --os_patch_level 2035-06 \
		--cmdline "console=null" -o "$OUT"/shim-boot.img
fi
# Host render of the console layout.
gcc -O1 -Wall -o "$OUT"/host_test console.c host_test.c && "$OUT"/host_test
ls -l "$OUT"/Image "$OUT"/shim-boot.img
