"""Check the actual libraries shipped in the release bundle, including plugins."""
import struct
import sys
from zipfile import ZipFile

abis = {"armeabi-v7a", "arm64-v8a", "x86_64"}
with ZipFile(sys.argv[1]) as bundle:
    paths = set(bundle.namelist())
    for abi in abis:
        for library in ("libapp.so", "libflutter.so", "libregelmaessig_transfer.so"):
            path = f"base/lib/{abi}/{library}"
            if path not in paths:
                sys.exit(f"Missing {path}")
    for path in sorted(paths):
        if not path.endswith(".so") or "/lib/" not in path:
            continue
        with bundle.open(path) as library:
            header = library.read(64)
            if header[:4] != b"\x7fELF" or header[5] != 1:
                sys.exit(f"Unexpected ELF format in {path}")
            if header[4] == 1 and "/armeabi-v7a/" in path:
                continue
            if header[4] != 2:
                sys.exit(f"Expected ELF64 in {path}")
            offset = struct.unpack_from("<Q", header, 32)[0]
            size, count = struct.unpack_from("<HH", header, 54)
            library.seek(offset)
            for _ in range(count):
                kind, _, start, address, _, _, _, align = struct.unpack_from(
                    "<IIQQQQQQ", library.read(size)
                )
                if kind == 1 and (align < 16384 or (address - start) % 16384):
                    sys.exit(f"ELF LOAD segment lacks 16 KiB alignment in {path}")
print("Required ABIs and 64-bit LOAD segments verified.")
