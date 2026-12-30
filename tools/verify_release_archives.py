"""Read-only ZIP/AOT and 64-bit ELF page-alignment checks; no device claim."""
import hashlib
import struct
import sys
import zipfile


def verify(path):
    with open(path, 'rb') as source:
        print(path, 'SHA256', hashlib.file_digest(source, 'sha256').hexdigest())
    with zipfile.ZipFile(path) as archive:
        assert archive.testzip() is None, 'ZIP CRC failure'
        names = archive.namelist()
        prefix = 'base/' if path.endswith('.aab') else ''
        supported = ('arm64-v8a', 'armeabi-v7a', 'x86_64')
        abis = [
            abi for abi in supported
            if any(name.startswith(prefix + 'lib/' + abi + '/') for name in names)
        ]
        assert abis, 'Missing native libraries'
        if path.endswith('.aab'):
            assert set(abis) == set(supported), 'Missing bundle ABI'
        for abi in abis:
            assert prefix + 'lib/' + abi + '/libapp.so' in names, 'Missing AOT: ' + abi
        checked = 0
        for name in names:
            if not name.startswith(prefix + 'lib/') or not name.endswith('.so'):
                continue
            data = archive.read(name)
            assert data[:4] == b'\x7fELF', name
            if data[4] != 2:
                continue  # 16KB requirement applies to the 64-bit libraries.
            assert data[5] == 1, 'Expected little-endian ELF'
            start = struct.unpack_from('<Q', data, 32)[0]
            size, count = struct.unpack_from('<HH', data, 54)
            headers = [struct.unpack_from('<IIQQQQQQ', data, start + index * size)
                       for index in range(count)]
            loads = 0
            for kind, flags, offset, address, physical, filesz, memsz, align in headers:
                if kind == 1:  # PT_LOAD
                    assert align >= 16384 and (address - offset) % 16384 == 0, name
                    loads += 1
                if kind == 0x6474E552:  # PT_GNU_RELRO
                    end = address + memsz
                    # Official guidance also permits RELRO occupying the entire
                    # remainder of its LOAD segment (no adjacent writable data).
                    isolated = any(h[0] == 1 and h[3] <= address and h[3] + h[6] == end
                                   for h in headers)
                    assert end % 16384 == 0 or isolated, name
            assert loads, name
            checked += 1
            print('PASS 16KB LOAD/RELRO', name)
        assert checked > 0 or abis == ['armeabi-v7a']
        print('PASS ZIP CRC, AOT presence for', ', '.join(abis),
              ';', checked, '64-bit libraries checked')


for filename in sys.argv[1:]:
    verify(filename)
