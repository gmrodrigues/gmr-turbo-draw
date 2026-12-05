#!/usr/bin/env python3
"""Fetch only the Linux release entry from the official template ZIP using ranges."""
import io
import pathlib
import urllib.request
import zipfile

URL = 'https://github.com/godotengine/godot-builds/releases/download/4.7.2-stable/Godot_v4.7.2-stable_export_templates.tpz'

class RemoteZip(io.RawIOBase):
    def __init__(self):
        self.position = 0
        request = urllib.request.Request(URL, headers={'Range': 'bytes=0-0', 'User-Agent': 'TurboDraw-build'})
        with urllib.request.urlopen(request, timeout=60) as response:
            if response.status != 206:
                raise RuntimeError('Servidor não aceita Range; download completo recusado.')
            self.url = response.url
            self.length = int(response.headers['Content-Range'].split('/')[-1])
    def seekable(self): return True
    def readable(self): return True
    def tell(self): return self.position
    def seek(self, offset, whence=0):
        self.position = offset if whence == 0 else (self.position if whence == 1 else self.length) + offset
        return self.position
    def read(self, size=-1):
        size = min(self.length - self.position, size if size >= 0 else self.length)
        if size <= 0: return b''
        start = self.position
        request = urllib.request.Request(self.url, headers={'Range': f'bytes={start}-{start+size-1}', 'User-Agent': 'TurboDraw-build'})
        with urllib.request.urlopen(request, timeout=60) as response:
            if response.status != 206 or not response.headers.get('Content-Range', '').startswith(f'bytes {start}-'):
                raise RuntimeError('Resposta Range inválida.')
            data = response.read(size + 1)
        if len(data) != size: raise RuntimeError('Download incompleto.')
        self.position += size
        return data

if __name__ == '__main__':
    import hashlib, sys
    target = pathlib.Path(sys.argv[1])
    with zipfile.ZipFile(RemoteZip()) as archive:
        data = archive.read('templates/linux_release.x86_64')
    digest = hashlib.sha256(data).hexdigest()
    # Official HTTPS source and ZIP CRC checked by zipfile; pinned digest checked below.
    expected = 'd9f79ab89b5ae369aeed11c6052d402e8218cd503bf85b4a235f9c30c46a7c63'
    if digest != expected:
        raise RuntimeError('SHA256 do template inesperado.')
    target.parent.mkdir(parents=True, exist_ok=True)
    target.write_bytes(data)
    target.chmod(0o755)
    print(f'{digest}  {target}')
