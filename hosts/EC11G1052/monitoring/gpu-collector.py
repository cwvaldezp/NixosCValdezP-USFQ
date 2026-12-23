import json
import subprocess
from http.server import BaseHTTPRequestHandler, HTTPServer

HOST = "127.0.0.1"
PORT = 18080

last_valid_power = None


def gpu_data():
    global last_valid_power

    cmd = [
        "@NVIDIA_SMI@",
        "--query-gpu=name,utilization.gpu,memory.used,memory.total,"
        "temperature.gpu,power.draw,pstate",
        "--format=csv,noheader,nounits",
    ]

    result = subprocess.run(
        cmd,
        capture_output=True,
        text=True,
        timeout=3,
        check=True,
    )

    parts = [x.strip() for x in result.stdout.strip().split(",")]

    if len(parts) != 7:
        raise RuntimeError("Respuesta inesperada de nvidia-smi")

    power = None

    try:
        candidate = float(parts[5])

        # Filtramos lecturas claramente anómalas.
        if 0 <= candidate <= 100:
            power = candidate
            last_valid_power = candidate
        else:
            power = last_valid_power
    except (ValueError, TypeError):
        power = last_valid_power

    return {
        "name": parts[0],
        "utilization": float(parts[1]),
        "memoryUsed": float(parts[2]),
        "memoryTotal": float(parts[3]),
        "temperature": float(parts[4]),
        "power": power,
        "pstate": parts[6],
    }


class Handler(BaseHTTPRequestHandler):

    def send_json(self, data, status=200):
        body = json.dumps(data).encode("utf-8")

        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        self.end_headers()

        self.wfile.write(body)

    def do_GET(self):
        if self.path == "/gpu":
            try:
                self.send_json(gpu_data())
            except Exception as exc:
                self.send_json(
                    {
                        "error": str(exc),
                        "available": False,
                    },
                    503,
                )
        else:
            self.send_json({"error": "Not found"}, 404)

    def log_message(self, format, *args):
        return


if __name__ == "__main__":
    server = HTTPServer((HOST, PORT), Handler)
    server.serve_forever()
