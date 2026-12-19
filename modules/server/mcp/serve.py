"""Serve the Zotero or Beeper MCP on a socket to callers with a Kanidm token."""

import json
import os
import sys
from pathlib import Path

import uvicorn
from fastmcp.client.transports import StreamableHttpTransport
from fastmcp.server import create_proxy
from fastmcp.server.auth import RemoteAuthProvider
from fastmcp.server.auth.providers.jwt import JWTVerifier


def zotero():
    from zotero_mcp.cli import setup_zotero_environment
    from zotero_mcp.server import mcp
    from zotero_mcp.toolsets import apply_toolsets

    setup_zotero_environment()
    apply_toolsets(mcp, transport="streamable-http")
    return mcp


def beeper():
    # the same login as the beeper command
    target = json.loads((Path.home() / ".beeper/targets/server.json").read_text())
    # auth replaces the caller's token, which the proxy would otherwise forward
    return create_proxy(
        StreamableHttpTransport(
            f"{target['baseURL']}/v0/mcp", auth=target["auth"]["accessToken"]
        ),
        name="Beeper",
    )


name, socket = sys.argv[1:]
issuer = os.environ["MCP_ISSUER"]
mcp = {"zotero": zotero, "beeper": beeper}[name]()
mcp.auth = RemoteAuthProvider(
    JWTVerifier(
        jwks_uri=f"{issuer}/public_key.jwk",
        issuer=issuer,
        audience=os.environ["MCP_AUDIENCE"],
        algorithm="ES256",
        required_scopes=[f"mcp:{name}"],
    ),
    authorization_servers=[issuer],
    base_url=os.environ["MCP_URL"],
)
uvicorn.run(mcp.http_app(stateless_http=True), uds=socket, log_level="warning")
