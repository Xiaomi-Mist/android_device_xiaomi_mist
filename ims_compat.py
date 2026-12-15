# SPDX-License-Identifier: Apache-2.0
"""Adapt the pinned stock IMS APK to the non-MIUI framework."""

import hashlib
import struct
import tempfile
import zlib
from pathlib import Path
from zipfile import ZipFile


def patch_ims_apk(apk_path: Path) -> None:
    with tempfile.TemporaryDirectory(dir=apk_path.parent) as tmp:
        patched_apk = Path(tmp) / apk_path.name
        with ZipFile(apk_path) as original, ZipFile(patched_apk, 'w') as patched:
            for entry in original.infolist():
                # Soong signs this APK with the ROM platform certificate.
                if entry.filename.startswith('META-INF/') and entry.filename.endswith(
                    ('.MF', '.SF', '.RSA', '.DSA', '.EC')
                ):
                    continue
                content = original.read(entry)
                if entry.filename == 'classes.dex':
                    content = patch_dex(content)
                patched.writestr(entry, content)
        patched_apk.chmod(apk_path.stat().st_mode & 0o777)
        patched_apk.replace(apk_path)


def patch_dex(content: bytes) -> bytes:
    if hashlib.sha1(content).hexdigest() != '9d29009602d539bf15aa7e20e26418ffaff8f517':
        raise ValueError('Unexpected Mist IMS dex. Recheck the isMiuiRom call sites.')

    dex = bytearray(content)
    # This stock dex calls TelephonyBaseUtilsStub.isMiuiRom() at four sites.
    # Return false in the same register and fill the remaining code units
    # with nops, preserving every branch target and all other IMS logic.
    call_sites = {0x52434: 0, 0x56c10: 13, 0x5938c: 1, 0x59710: 1}
    for offset, register in call_sites.items():
        original = bytes.fromhex('7100 2201 0000 0a') + bytes([register])
        if dex[offset:offset + 8] != original:
            raise ValueError(f'Unexpected isMiuiRom bytecode at {offset:#x}')
        dex[offset:offset + 8] = bytes([0x12, register]) + bytes(6)

    dex[12:32] = hashlib.sha1(dex[32:]).digest()
    struct.pack_into('<I', dex, 8, zlib.adler32(dex[12:]))
    return bytes(dex)
