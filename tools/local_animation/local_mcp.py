"""Launch one private Blender worker for the lifetime of the stdio session."""
import asyncio
from contextlib import contextmanager, ExitStack
from threading import Lock
import json
import os
from pathlib import Path
import secrets
import socket
import subprocess
import sys
import time

HERE = Path(__file__).resolve().parent
LOCAL = HERE.parents[1]/".animation-local"
BLENDER = os.getenv("LH_BLENDER",r"C:\Program Files\Blender Foundation\Blender 5.3\blender.exe")

async def probe(directory):
    from mcp import ClientSession, StdioServerParameters
    from mcp.client.stdio import stdio_client
    params = StdioServerParameters(command=sys.executable,args=[str(Path(__file__).resolve()),str(directory/"candidate.blend")],
                                   env=os.environ.copy())
    async with stdio_client(params) as pipes, ClientSession(*pipes) as session:
        await session.initialize()
        names = [t.name for t in (await session.list_tools()).tools]
        result = {"tools":names}
        for name,args in [("ping_blender",{}),("inspect_rig",{"armature_name":"Armature"})]:
            response = await session.call_tool(name,args)
            if response.isError:
                raise RuntimeError(response.content)
            result[name] = response.content[0].text
        (directory/"mcp.json").write_text(json.dumps(result,indent=2))
        print(len(names),result["ping_blender"])

@contextmanager
def worker():
    with socket.socket() as sock:
        sock.bind(("127.0.0.1",0))
        port = str(sock.getsockname()[1])
    marker = LOCAL / ("worker-"+secrets.token_hex(10))
    os.environ.update(BLENDER_MCP_HOST="127.0.0.1",BLENDER_MCP_PORT=port,
                      BLENDER_MCP_TOKEN=secrets.token_hex(32),LH_MCP_MARKER=str(marker))
    blend = Path(sys.argv[1]) if len(sys.argv)>1 else LOCAL/"base.blend"
    with (LOCAL/f"bridge-{port}.log").open("w") as log:
        process = subprocess.Popen([BLENDER,"-b","--factory-startup","--disable-autoexec",str(blend.resolve(strict=True)),
                                    "-t","4","--python-exit-code","1","-P",str(HERE/"worker.py")],
                                   stdin=subprocess.DEVNULL,stdout=log,stderr=log)
        try:
            for _ in range(300):
                if marker.exists():
                    break
                if process.poll() is not None:
                    raise RuntimeError(log.name)
                time.sleep(.1)
            else:
                raise TimeoutError(log.name)
            yield
        finally:
            marker.unlink(missing_ok=True)
            try:
                process.wait(5)
            except subprocess.TimeoutExpired:
                process.terminate()
                process.wait()

def serve():
    # Listing tools should not start Blender in every Codex session.
    from blender_animation_mcp import server
    lock = Lock()
    original = server._bridge
    with ExitStack() as sessions:
        ready = False
        def connect():
            nonlocal ready
            with lock:
                if not ready:
                    sessions.enter_context(worker())
                    ready = True
            return original()
        server._bridge = connect
        server.main()

if __name__ == "__main__":
    if sys.argv[1:2]==["--probe"]:
        asyncio.run(probe(Path(sys.argv[2]).resolve()))
    else:
        serve()
