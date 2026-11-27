"""A cover from the collection that isn't there (no picture in the file or folder) falls back to iTunes."""
import asyncio

from fastapi import HTTPException

from jplay.display import app as display


def run(coro):
    return asyncio.run(coro)


def test_missing_collection_cover_uses_itunes(monkeypatch):
    async def missing(url):
        raise HTTPException(404, "No picture there")
    monkeypatch.setattr(display.imgproxy, "fetch", missing)
    assert run(display.checked_cover("http://192.168.1.233/api/cover/7", "https://itunes/x.jpg")) == "https://itunes/x.jpg"
    assert run(display.checked_cover("http://192.168.1.233/api/cover/7", "/static/default_cover.png")) == ""


def test_working_collection_cover_is_kept(monkeypatch):
    async def ok(url):
        return b"jpg", "image/jpeg"
    monkeypatch.setattr(display.imgproxy, "fetch", ok)
    assert run(display.checked_cover("http://192.168.1.233/api/cover/7", "https://itunes/x.jpg")).endswith("/7")


def test_shazam_cover_untouched():
    assert run(display.checked_cover("https://is1.mzstatic.com/a.jpg", "")) == "https://is1.mzstatic.com/a.jpg"
