"""A song recognised from the stream that the station also names: it brings the cover and the place in the song."""
from jplay.display import players


def test_same_song_ignores_punctuation_and_versions():
    rec = {"artist": "Fontaines DC", "title": "Japan (Radio Edit)"}
    assert players.same_song(rec, "Fontaines D.C.", "Japan")
    assert not players.same_song(rec, "Fontaines D.C.", "Starburster")
    assert not players.same_song(rec, "Someone Else", "Japan")
    assert not players.same_song({"artist": "", "title": ""}, "A", "B")
