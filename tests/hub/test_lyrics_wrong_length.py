"""A wrong song length (a radio stream's playing time) mustn't hide lyrics LRCLIB has."""
from jplay.common import lrclib


class FakeSession:
    def __init__(self):
        self.asked = []

    def get(self, url, headers=None, timeout=None, params=None):
        self.asked.append((url, dict(params or {})))
        recs = [{"id": 1, "trackName": "Supernova", "artistName": "Snoh Aalegra", "albumName": "Legendary Love",
                 "duration": 171.0, "syncedLyrics": "[00:01.00]Hi", "plainLyrics": "Hi", "instrumental": False}]
        body = None if url.endswith("/get") else recs

        class R:
            status_code = 404 if body is None else 200

            def json(self):
                return body
        return R()


def test_wrong_length_still_finds():
    ans = lrclib.fetch("Snoh Aalegra", "Supernova", "Legendary Love", 1797, session=FakeSession())
    assert ans["found"] and ans["lrclib_id"] == 1


def test_right_length_asks_once():
    s = FakeSession()
    assert lrclib.fetch("Snoh Aalegra", "Supernova", "", 172, session=s)["found"]
    assert len(s.asked) == 1


def test_really_missing_stays_missing():
    class Empty(FakeSession):
        def get(self, url, headers=None, timeout=None, params=None):
            class R:
                status_code = 200

                def json(self):
                    return []
            return R()
    assert not lrclib.fetch("Nobody", "Nothing", "", 200, session=Empty())["found"]
