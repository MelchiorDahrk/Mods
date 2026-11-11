"""Build the No Voiced Greetings add-on. Load it after the core ESP."""

import argparse
from pathlib import Path
import re
import struct
from tempfile import TemporaryDirectory


ROOT = Path(__file__).resolve().parent.parent
SOURCE = ROOT / "00 Core" / "TheSearchForTheWhiteWave.ESP"
OUTPUT = ROOT / "06 No Voiced Greetings" / "TheSearchForTheWhiteWave_NoVoicedGreetings.ESP"

TAG_AND_SIZE = struct.Struct("<4sI")
RECORD_HEADER_SIZE = 16
SUBRECORD_HEADER_SIZE = 8
SAY_COMMAND = re.compile(
    rb'^[ \t]*(?:(?:"[^"\r\n]+"|[^\s";]+?)[ \t]*->[ \t]*)?'
    rb'say(?=[ \t,;"\r\n]|$)(?![ \t]*->)',
    re.IGNORECASE,
)


def read_chunks(data, header_size):
    """Read TES3 records or subrecords, preserving any record flags."""
    offset = 0
    while offset < len(data):
        start = offset + header_size
        if start > len(data):
            raise ValueError(f"Truncated TES3 header at offset {offset}")
        tag, size = TAG_AND_SIZE.unpack_from(data, offset)
        end = start + size
        if end > len(data):
            raise ValueError(f"Truncated {tag!r} data at offset {offset}")
        yield tag, data[offset + TAG_AND_SIZE.size:start], data[start:end]
        offset = end


def encode_chunk(tag, flags, data):
    return TAG_AND_SIZE.pack(tag, len(data)) + flags + data


def strip_say_from_info(info):
    """Return an updated INFO payload, or None if it needs no override."""
    subrecords = []
    changed = False
    for tag, flags, data in read_chunks(info, SUBRECORD_HEADER_SIZE):
        if tag == b"BNAM":
            # Operate on bytes so other script text and its line endings survive.
            script = data.rstrip(b"\0")
            kept = b"".join(
                line for line in script.splitlines(keepends=True)
                if not SAY_COMMAND.match(line)
            )
            if kept != script:
                changed = True
                if not kept.strip():
                    continue  # An absent BNAM represents an empty result script.
                data = kept + data[len(script):]
        subrecords.append(encode_chunk(tag, flags, data))
    return b"".join(subrecords) if changed else None


def build_addon(source):
    records = read_chunks(source, RECORD_HEADER_SIZE)
    tag, flags, header = next(records, (None, None, None))
    if tag != b"TES3":
        raise ValueError("Expected a Morrowind TES3 plugin")
    header_chunks = list(read_chunks(header, SUBRECORD_HEADER_SIZE))
    if not header_chunks or header_chunks[0][0] != b"HEDR" or len(header_chunks[0][2]) != 300:
        raise ValueError("Expected a 300-byte TES3 HEDR subrecord")

    overrides = []
    topic = None
    topic_written = False
    changed_infos = 0
    for name, record_flags, data in records:
        if name == b"DIAL":
            topic = encode_chunk(name, record_flags, data)
            topic_written = False
        elif name == b"INFO":
            if topic is None:
                raise ValueError("Found an INFO record without a preceding DIAL")
            updated = strip_say_from_info(data)
            if updated is not None:
                if not topic_written:
                    overrides.append(topic)
                    topic_written = True
                overrides.append(encode_chunk(name, record_flags, updated))
                changed_infos += 1
        else:
            topic = None

    # Keep the core's master list and update HEDR's count (excluding TES3).
    hedr_tag, hedr_flags, hedr = header_chunks[0]
    header_chunks[0] = (hedr_tag, hedr_flags, hedr[:-4] + struct.pack("<I", len(overrides)))
    header = b"".join(encode_chunk(*chunk) for chunk in header_chunks)
    return encode_chunk(tag, flags, header) + b"".join(overrides), changed_infos


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--source", type=Path, default=SOURCE, help="Core ESP to read")
    parser.add_argument("--output", type=Path, default=OUTPUT, help="Add-on ESP to write")
    args = parser.parse_args()

    try:
        if args.source.resolve() == args.output.resolve():
            raise ValueError("The source and output must be different files")
        addon, changed_infos = build_addon(args.source.read_bytes())
        # Replace the add-on only after it has been fully written.
        with TemporaryDirectory(dir=args.output.parent) as temp_dir:
            temp_file = Path(temp_dir) / args.output.name
            temp_file.write_bytes(addon)
            temp_file.replace(args.output)
    except (OSError, ValueError) as error:
        parser.exit(1, f"Could not generate the add-on: {error}\n")
    print(f"Wrote {args.output} ({changed_infos} dialogue results updated).")


if __name__ == "__main__":
    main()
