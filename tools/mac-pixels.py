"""For tools/try-mac.sh.   mac-pixels.py PICTURE.bmp R G B      how many pixels have about this colour
                          mac-pixels.py make FOLDER            pictures of one colour: green.png, blue.png, and moves.gif, which is red and green in turn"""
import struct
import sys
import zlib


def png(path, colour, w=900, h=700):
    def part(name, data):
        return struct.pack(">I", len(data)) + name + data + struct.pack(">I", zlib.crc32(name + data))
    rows = (b"\0" + bytes(colour) * w) * h
    open(path, "wb").write(b"\x89PNG\r\n\x1a\n" + part(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0)) + part(b"IDAT", zlib.compress(rows)) + part(b"IEND", b""))


def gif(path, colours, w=300, h=240):
    out = b"GIF89a" + struct.pack("<HHBBB", w, h, 0x91, 0, 0) + b"".join(map(bytes, colours)) + bytes(3 * (4 - len(colours))) + b"!\xff\x0bNETSCAPE2.0\x03\x01\0\0\0"
    for n in range(len(colours)):
        # Three bits for each code: the table is thrown away before it would need four.
        codes = []
        for _ in range(w * h // 2): codes += [4, n, n]
        data, held, have = bytearray(), 0, 0
        for c in codes + [5]:
            held |= c << have; have += 3
            while have >= 8: data.append(held & 255); held >>= 8; have -= 8
        data.append(held)
        out += b"!\xf9\x04\x04" + struct.pack("<H", 40) + b"\0\0," + struct.pack("<HHHHB", 0, 0, w, h, 0) + b"\x02"
        for i in range(0, len(data), 255): out += bytes([len(data[i:i + 255])]) + data[i:i + 255]
        out += b"\0"
    open(path, "wb").write(out + b";")


if sys.argv[1] == "make":
    png(sys.argv[2] + "/green.png", (0, 200, 83))
    png(sys.argv[2] + "/blue.png", (41, 98, 255))
    gif(sys.argv[2] + "/moves.gif", [(255, 60, 60), (60, 160, 60)])
else:
    b = open(sys.argv[1], "rb").read()
    want = [int(x) for x in sys.argv[2:5]]
    at, (w, h), deep = struct.unpack_from("<I", b, 10)[0], struct.unpack_from("<ii", b, 18), struct.unpack_from("<H", b, 28)[0] // 8
    row = (w * deep + 3) // 4 * 4
    n = 0
    for y in range(0, abs(h), 2):
        for x in range(at + y * row, at + y * row + w * deep, deep * 2):
            n += abs(b[x + 2] - want[0]) < 45 and abs(b[x + 1] - want[1]) < 45 and abs(b[x] - want[2]) < 45
    print(n * 4)
