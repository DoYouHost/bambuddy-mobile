"""A Brother QL on port 9100, as far as bambuddy's driver asks it (#3612).

Answers the status request with a QL holding 62 mm continuous tape, takes the
job, and says nothing more: the driver counts a silent printer as done once the
job is sent.
"""

import socketserver

STATUS_REQUEST = b"\x1biS"


def status() -> bytes:
    block = bytearray(32)
    block[0:4] = b"\x80\x20\x42\x34"
    block[5] = block[6] = 0x30
    block[10] = 62  # tape width, mm
    block[11] = 0x0A  # continuous
    return bytes(block)


class Printer(socketserver.BaseRequestHandler):
    def handle(self) -> None:
        seen = b""
        answered = False
        while chunk := self.request.recv(65536):
            if not answered:
                seen += chunk
                if STATUS_REQUEST in seen:
                    self.request.sendall(status())
                    answered = True


class Server(socketserver.ThreadingTCPServer):
    allow_reuse_address = True
    daemon_threads = True


with Server(("0.0.0.0", 9100), Printer) as server:
    server.serve_forever()
