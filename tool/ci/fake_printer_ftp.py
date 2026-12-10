"""The stand-in printer's file storage: implicit FTPS on port 990.

The server uploads a job here before it tells the printer to start it
(backend/app/services/bambu_ftp.py), so without it no queued job is ever
dispatched. It runs in the broker's network namespace, where the printer's
address points. Files live in memory and are shared by every printer at this
address; any login is taken, and a listing is always empty.

    python fake_printer_ftp.py <cert> <key>
"""

import socket
import socketserver
import ssl
import sys

files: dict[str, bytes] = {}
context = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
# Under TLS 1.3 the unread session tickets turn the client's close of a data
# connection into a reset, and the upload gets no "226".
context.maximum_version = ssl.TLSVersion.TLSv1_2


class Session(socketserver.BaseRequestHandler):
    def setup(self):
        self.control = context.wrap_socket(self.request, server_side=True)
        self.lines = self.control.makefile("rb")
        self.listener = None
        self.protected = True

    def reply(self, text: str):
        self.control.sendall(f"{text}\r\n".encode())

    def handle(self):
        self.reply("220 stand-in printer")
        while line := self.lines.readline():
            command, _, argument = line.decode().strip().partition(" ")
            if command.upper() == "QUIT":
                self.reply("221 bye")
                return
            handler = getattr(self, f"do_{command.upper()}", None)
            if handler:
                handler(argument)
            else:
                self.reply("200 ok")

    def do_USER(self, _):
        self.reply("331 password")

    def do_PASS(self, _):
        self.reply("230 logged in")

    def do_PROT(self, level):
        self.protected = level.upper() == "P"
        self.reply("200 ok")

    def do_CWD(self, _):
        self.reply("250 ok")

    def do_PWD(self, _):
        self.reply('257 "/"')

    def do_PASV(self, _):
        host = self.control.getsockname()[0]
        self.listener = socket.create_server((host, 0))
        self.listener.settimeout(30)
        port = self.listener.getsockname()[1]
        self.reply(f"227 Entering Passive Mode ({host.replace('.', ',')},{port >> 8},{port & 255})")

    def data(self):
        """The data connection, announced first: the client starts its TLS only
        after the 150."""
        conn, _ = self.listener.accept()
        self.listener.close()
        self.reply("150 go on")
        conn.settimeout(30)
        return context.wrap_socket(conn, server_side=True) if self.protected else conn

    def do_STOR(self, name):
        with self.data() as conn:
            received = bytearray()
            try:
                while chunk := conn.recv(65536):
                    received += chunk
            except ssl.SSLEOFError:
                pass  # closed without close_notify
        files[name.lstrip("/")] = bytes(received)
        print(f"stored {name} ({len(received)} bytes)", flush=True)
        self.reply("226 done")

    @staticmethod
    def end_tls(conn):
        """The client unwraps TLS after reading, and waits for the answer."""
        if isinstance(conn, ssl.SSLSocket):
            try:
                conn.unwrap()
            except OSError:
                pass

    def do_RETR(self, name):
        content = files.get(name.lstrip("/"))
        if content is None:
            self.reply("550 not found")
            return
        with self.data() as conn:
            conn.sendall(content)
            self.end_tls(conn)
        self.reply("226 done")

    def do_LIST(self, _):
        with self.data() as conn:
            self.end_tls(conn)
        self.reply("226 done")

    do_NLST = do_LIST

    def do_SIZE(self, name):
        content = files.get(name.lstrip("/"))
        self.reply("550 not found" if content is None else f"213 {len(content)}")

    def do_DELE(self, name):
        found = files.pop(name.lstrip("/"), None) is not None
        self.reply("250 deleted" if found else "550 not found")


class Server(socketserver.ThreadingTCPServer):
    allow_reuse_address = True
    daemon_threads = True


if __name__ == "__main__":
    context.load_cert_chain(sys.argv[1], sys.argv[2])
    Server(("0.0.0.0", 990), Session).serve_forever()
