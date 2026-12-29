"""Asks a window to close, as the X in its title bar does: close-window.py WINDOW_ID. (xdotool's own way ends the program.)"""
import ctypes, sys

X = ctypes.CDLL("libX11.so.6")
X.XOpenDisplay.restype = ctypes.c_void_p
X.XInternAtom.restype = ctypes.c_ulong
X.XInternAtom.argtypes = [ctypes.c_void_p, ctypes.c_char_p, ctypes.c_int]


class Message(ctypes.Structure):
    _fields_ = [("type", ctypes.c_int), ("serial", ctypes.c_ulong), ("sent", ctypes.c_int), ("display", ctypes.c_void_p),
                ("window", ctypes.c_ulong), ("kind", ctypes.c_ulong), ("format", ctypes.c_int), ("data", ctypes.c_long * 5)]


class Event(ctypes.Union):
    _fields_ = [("message", Message), ("room", ctypes.c_long * 24)]


d = X.XOpenDisplay(None)
w = int(sys.argv[1])
e = Event()
e.message = Message(33, 0, 1, d, w, X.XInternAtom(d, b"WM_PROTOCOLS", 0), 32, (ctypes.c_long * 5)(X.XInternAtom(d, b"WM_DELETE_WINDOW", 0), 0, 0, 0, 0))
X.XSendEvent(ctypes.c_void_p(d), ctypes.c_ulong(w), 0, ctypes.c_long(0), ctypes.byref(e))
X.XFlush(ctypes.c_void_p(d))
