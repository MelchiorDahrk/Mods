"""Build OXA's TES3 ESP using the installed master file sizes."""
import argparse
from pathlib import Path
from struct import pack

DATA = Path(__file__).resolve().parents[1] / "00 Core"
MASTERS = ("Morrowind.esm", "Tribunal.esm", "Bloodmoon.esm")
INDICES = ("andra", "beran", "falas", "falen", "hlor", "indo", "maran", "roth", "telas", "valen")
# The original engine requires a real CELL record for each GetPCCell argument.
BASES = (
    "Abinabi", "Ainab", "Assemanu", "Bensamsi", "Hassour",
    "Ilunibi, Blackened Heart", "Ilunibi, Carcass of the Saint", "Ilunibi, Marowak's Spine",
    "Ilunibi, Soul's Rattle", "Ilunibi, Tainted Marrow",
    "Mamaea, Sanctum of Awakening", "Mamaea, Sanctum of Black Hope", "Mamaea, Shrine of Pitted Dreams",
    "Maran-Adon", "Missamsi", "Piran", "Rissun", "Salmantu", "Sanit", "Sennananit",
    "Sharapli", "Subdun", "Yakin", "Kogoruhn", "Dagoth Ur", "Endusal, Kagrenac's study", "Odrosal",
    "Tureynulal", "Vemynal", "Ald-ruhn, Hanarai Assutlanipal's House",
)
LUA_TRACKERS = {"caravan": 9, "khuul": 1, "werewolf": 1, "racers": 1, "flight": 1, "courier": 1}


def string(value):
    return value.encode("ascii") + b"\0"


def sized(value):
    raw = value.encode("ascii")
    return bytes((len(raw),)) + raw


def subrecord(tag, data):
    return pack("<4sI", tag.encode("ascii"), len(data)) + data


def record(tag, *items):
    data = b"".join(items)
    return pack("<4sIII", tag.encode("ascii"), len(data), 0, 0) + data


def condition(expression, source, body, reference=None):
    """Return one vanilla IF block. The skip field counts statements, including nested ENDIFs."""
    indent = "\n".join("    " + command[0].replace("\n", "\n    ") for command in body)
    lines = f"if ( {source} )\n{indent}\nendif"
    count = sum(command[2] for command in body)
    binary = b"\x06\x01" + bytes((count, len(expression))) + expression
    if reference:
        binary = b"\x0c\x01" + sized(reference) + binary
    binary += b"".join(command[1] for command in body) + b"\x09\x01"
    return lines, binary, count + 2


def set_one(variable, operand):
    return f"set {variable} to 1", b"\x05\x01" + operand + b"\x02 1", 1


def write_tracker(key, threshold, record_number):
    flag = f"OXA_{key}"
    name = f"OXA_track_{key}"
    encoded_flag = b"G" + sized(flag)
    stop = (f"StopScript {name}", b"\x1c\x10" + sized(name), 1)
    done = condition(b" " + encoded_flag + f" >= {threshold}".encode(), f"{flag} >= {threshold}", [stop])
    locals_ = []
    commands = []
    if key in {"propylon", "vivec", "sleepers"}:
        commands.append(condition(b" " + encoded_flag + b" >= 1", f"{flag} >= 1",
                                  [stop, ("return", b"\x24\x01", 1)]))
    if key == "propylon":
        for i, index in enumerate(INDICES, 1):
            item = f"index_{index}"
            local = f"found{i}"
            locals_.append(local)
            operand = b"s" + pack("<H", i)
            commands.append(condition(b" X\xfd\x10 o" + sized(item) + b" > 0",
                                      f'player->GetItemCount "{item}" > 0',
                                      [set_one(local, operand)], reference="player"))
        complete = [set_one(flag, encoded_flag), stop]
        for i, local in reversed(list(enumerate(locals_, 1))):
            complete = [condition(b" s" + pack("<H", i) + b" == 1", f"{local} == 1", complete)]
        commands.extend(complete)
    elif key == "vivec":
        commands.append(condition(b" X\xfe\x10 o" + sized("vivec_god") + b" > 0",
                                  'GetDeadCount "vivec_god" > 0', [set_one(flag, encoded_flag), stop]))
    elif key == "sleepers":
        for base in BASES:
            commands.append(condition(b" X\x12\x11 c" + sized(base) + b" == 1",
                                      f'GetPCCell "{base}" == 1', [set_one(flag, encoded_flag), stop,
                                      ("return", b"\x24\x01", 1)]))
    else:
        commands.append(done)
    raw_locals = b"".join(string(local) for local in locals_)
    script = [f"Begin {name}", *(f"short {local}" for local in locals_),
              *(command[0] for command in commands), f"End {name}"]
    bytecode = b"".join(command[1] for command in commands) + b"\x01\x01"
    header = pack("<32s5I", name.encode(), len(locals_), 0, 0, len(bytecode), len(raw_locals))
    fields = [subrecord("SCHD", header)]
    if raw_locals:
        fields.append(subrecord("SCVR", raw_locals))
    fields.extend((subrecord("SCDT", bytecode), subrecord("SCTX", "\r\n".join(script).encode() + b"\r\n")))
    return [
        record("GLOB", subrecord("NAME", string(flag)), subrecord("FNAM", b"s"), subrecord("FLTV", pack("<f", 0))),
        record("SCPT", *fields),
        record("SSCR", subrecord("DATA", f"{record_number:017d}".encode()), subrecord("NAME", name.encode())),
    ]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("masters", type=Path, help="Directory containing the three official masters")
    args = parser.parse_args()
    records = []
    trackers = {**LUA_TRACKERS, "propylon": 1, "vivec": 1, "sleepers": 1}
    for index, (key, threshold) in enumerate(trackers.items(), 1):
        records.extend(write_tracker(key, threshold, index))
    description = b"Adds the 50 Xbox achievements through MWSE or OpenMW achievement frameworks."
    header = [subrecord("HEDR", pack("<fI32s256sI", 1.3, 0, b"OXA", description, len(records)))]
    for name in MASTERS:
        header.extend((subrecord("MAST", string(name)), subrecord("DATA", pack("<Q", (args.masters / name).stat().st_size))))
    (DATA / "Official Xbox Achievements.ESP").write_bytes(record("TES3", *header) + b"".join(records))


if __name__ == "__main__":
    main()
