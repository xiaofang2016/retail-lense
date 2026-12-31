from services import api_client
from services.api_client import ApiError


def test_backend_url_unchanged_outside_docker(monkeypatch):
    monkeypatch.setattr(api_client, "_in_docker", lambda: False)
    monkeypatch.setattr(api_client.socket, "getaddrinfo", lambda *args, **kwargs: [])
    monkeypatch.setenv("BACKEND_URL", "http://localhost:8000")
    assert api_client.backend_url() == "http://localhost:8000"


def test_backend_url_rewrites_loopback_inside_docker(monkeypatch):
    monkeypatch.setattr(api_client, "_in_docker", lambda: True)
    monkeypatch.setattr(api_client.socket, "getaddrinfo", lambda *args, **kwargs: [])
    monkeypatch.setenv("BACKEND_URL", "http://localhost:8000")
    assert api_client.backend_url() == "http://host.docker.internal:8000"


def test_backend_url_keeps_private_ip(monkeypatch):
    monkeypatch.setattr(api_client, "_in_docker", lambda: True)
    monkeypatch.setattr(api_client.socket, "getaddrinfo", lambda *args, **kwargs: [])
    monkeypatch.setenv("BACKEND_URL", "http://172.31.37.113:8000")
    assert api_client.backend_url() == "http://172.31.37.113:8000"


def test_backend_url_raises_when_host_does_not_resolve(monkeypatch):
    monkeypatch.setattr(api_client, "_in_docker", lambda: True)
    monkeypatch.setenv("BACKEND_URL", "http://backend:8000")

    def _fail(*args, **kwargs):
        raise api_client.socket.gaierror(-2, "Name or service not known")

    monkeypatch.setattr(api_client.socket, "getaddrinfo", _fail)
    try:
        api_client.backend_url()
    except ApiError as exc:
        assert exc.status_code == 503
        assert "backend" in exc.detail
    else:
        raise AssertionError("expected ApiError")
