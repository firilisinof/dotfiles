import json
import os
import subprocess
import sys
import tempfile
import threading
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer


class BeeperSetupHandler(BaseHTTPRequestHandler):
    def reply(self, body, status=200):
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.end_headers()
        self.wfile.write(json.dumps(body).encode())

    def do_GET(self):
        if self.path == "/v1/app/setup":
            self.reply(self.server.session)
        elif self.path.startswith("/v1/accounts"):
            self.reply([])
        else:
            self.reply({}, 404)

    def do_POST(self):
        body = json.loads(
            self.rfile.read(int(self.headers.get("Content-Length", 0))) or "{}"
        )
        if self.path == "/v1/app/setup/start":
            self.reply({"setupRequestID": "fixture", "signInMethods": ["email"]})
        elif self.path == "/v1/app/setup/email" and body == {
            "setupRequestID": "fixture",
            "email": "test@example.invalid",
        }:
            self.reply(None, 204)
        elif self.path == "/v1/app/setup/response" and body == {
            "setupRequestID": "fixture",
            "response": "test-code",
        }:
            self.reply({"matrix": {"accessToken": "fixture-token"}})
        elif self.path == "/v1/app/setup/verifications/fixture/sas/confirm":
            self.server.confirmations += 1
            if self.server.confirmations == 1:
                self.reply({"session": self.server.session})
            else:
                self.reply({"message": "verification already complete"}, 409)
        else:
            self.reply({}, 400)


with (
    ThreadingHTTPServer(("127.0.0.1", 0), BeeperSetupHandler) as server,
    tempfile.TemporaryDirectory() as home,
):
    server.session = {"state": "ready"}
    server.confirmations = 0
    threading.Thread(target=server.serve_forever, daemon=True).start()
    url = f"http://127.0.0.1:{server.server_port}"

    def beeper(*args):
        result = subprocess.check_output(
            [sys.argv[1], *args, "--json"],
            env={**os.environ, "HOME": home, "BEEPER_CLI_CONFIG_DIR": home},
            text=True,
            timeout=30,
        )
        return json.loads(result)["data"]

    beeper("targets", "add", "remote", "server", url, "--default")
    request = beeper("auth", "email", "start", "--email", "test@example.invalid")
    login = beeper(
        "auth",
        "email",
        "response",
        "--setup-request-id",
        request["setupRequestID"],
        "--code",
        "test-code",
    )
    assert login["readiness"]["state"] == "ready"
    assert beeper("auth", "status")["authenticated"]
    server.session = {
        "state": "needs-verification",
        "verification": {"id": "fixture", "availableActions": ["sas.confirm"]},
    }
    beeper("verify", "--yes")
    assert server.confirmations == 1
    server.shutdown()
