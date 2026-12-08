#!/usr/bin/env python3
"""Быстрый разбор структуры DjVu без декодирования изображений.

Считает страницы, находит текстовый слой, оглавление и размеры страниц
по чанкам INFO. Полезен для проверки книг перед импортом в DJView.

Использование:
    python tools/inspect_djvu.py Fixtures/*.djvu
"""

from __future__ import annotations

import json
import struct
import sys
from pathlib import Path


def u16(data: bytes, offset: int) -> int:
    return struct.unpack_from(">H", data, offset)[0]


def u32(data: bytes, offset: int) -> int:
    return struct.unpack_from(">I", data, offset)[0]


def iter_chunks(data: bytes, start: int, end: int):
    offset = start
    while offset + 8 <= end:
        chunk_id = data[offset:offset + 4].decode("latin-1")
        length = u32(data, offset + 4)
        payload_start = offset + 8
        payload_end = payload_start + length
        if payload_end > end:
            raise ValueError(f"чанк {chunk_id} выходит за границы файла")
        yield chunk_id, payload_start, payload_end
        offset = payload_end + (length & 1)


def parse_info(data: bytes, start: int, end: int) -> dict:
    payload = data[start:end]
    info: dict = {}
    if len(payload) >= 2:
        info["width"] = (payload[0] << 8) + payload[1]
    if len(payload) >= 4:
        info["height"] = (payload[2] << 8) + payload[3]
    if len(payload) >= 8 and payload[7] != 0xFF:
        info["dpi"] = (payload[7] << 8) + payload[6]
    if len(payload) >= 10:
        flags = payload[9]
        rotation = {6: 1, 2: 2, 5: 3}.get(flags & 0x7, 0)
        info["rotation"] = rotation
    return info


def parse_page(data: bytes, start: int, end: int) -> dict:
    """Разбирает FORM:DJVU: размер, текстовый слой, аннотации, миниатюру."""
    page = {
        "width": None,
        "height": None,
        "dpi": None,
        "orientation": None,
        "text_layer": False,
        "annotations": False,
        "thumbnail": False,
        "chunks": [],
    }
    for chunk_id, chunk_start, chunk_end in iter_chunks(data, start + 4, end):
        page["chunks"].append(chunk_id)
        if chunk_id == "INFO":
            page.update(parse_info(data, chunk_start, chunk_end))
        elif chunk_id in ("TXTz", "TXTa"):
            page["text_layer"] = True
        elif chunk_id in ("ANTz", "ANTa"):
            page["annotations"] = True
        elif chunk_id == "THUM":
            page["thumbnail"] = True
    return page


def inspect(path: Path) -> dict:
    data = path.read_bytes()
    result: dict = {
        "file": path.name,
        "size": len(data),
        "valid": False,
        "error": None,
    }

    if len(data) < 16 or data[:4] != b"AT&T" or data[4:8] != b"FORM":
        result["error"] = "нет заголовка AT&TFORM"
        return result

    form_length = u32(data, 8)
    form_type = data[12:16].decode("latin-1")
    body_end = 12 + form_length
    result["form"] = form_type

    if body_end > len(data):
        result["error"] = f"FORM обещает {body_end} байт, а файл {len(data)}"
        return result

    result["trailing_bytes"] = len(data) - body_end
    result["valid"] = True

    if form_type == "DJVU":
        result["pages"] = [parse_page(data, 12, body_end)]
        result["page_count"] = 1
        return result

    if form_type == "DJVI":
        result["error"] = "многофайловый (indirect) DjVu не поддерживается"
        result["page_count"] = None
        return result

    if form_type != "DJVM":
        result["error"] = f"неизвестный контейнер {form_type!r}"
        return result

    pages = []
    has_navigation = False
    has_includes = False
    root_chunks = []
    for chunk_id, chunk_start, chunk_end in iter_chunks(data, 16, body_end):
        root_chunks.append(chunk_id)
        if chunk_id == "NAVM":
            has_navigation = True
        elif chunk_id == "INCL":
            has_includes = True
        elif chunk_id == "FORM":
            inner_type = data[chunk_start:chunk_start + 4].decode("latin-1")
            if inner_type == "DJVU":
                pages.append(parse_page(data, chunk_start, chunk_end))
            elif inner_type == "THUM":
                continue

    result["page_count"] = len(pages)
    result["outline"] = has_navigation
    result["shared_annotations"] = has_includes
    result["root_chunks"] = root_chunks
    result["pages"] = pages
    return result


def main(argv: list[str]) -> int:
    paths = [Path(arg) for arg in argv[1:]]
    if not paths:
        print("Укажите файлы .djvu", file=sys.stderr)
        return 2

    reports = [inspect(path) for path in paths]
    for report in reports:
        print(json.dumps(report, ensure_ascii=False, indent=2))
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv))
