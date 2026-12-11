# shortcut: kaynak silinmis, yalnizca Python 3.12 pyc; surum degisince gercek .py geri yaz
import marshal
from pathlib import Path

exec(
    marshal.loads(
        (
            Path(__file__).resolve().parent / "__pycache__" / "web_app.cpython-312.pyc"
        ).read_bytes()[16:]
    ),
    globals(),
)
