#!/usr/bin/env python3
"""Offline T-SQL migration inventory; never executes or rewrites input."""
import argparse
import json
import re
from dataclasses import dataclass
from pathlib import Path

GO = re.compile(r"^[ \t]*GO(?:[ \t]+([0-9]+))?[ \t]*(?:--[^\r\n]*)?$", re.I)
PATTERNS = {
    "top": r"\bTOP\b",
    "identity": r"\bIDENTITY\b",
    "table_hint": r"\b(?:NOLOCK|UPDLOCK|READPAST|HOLDLOCK)\b",
    "exception": r"\b(?:TRY|CATCH|THROW|RAISERROR)\b",
    "procedure": r"\b(?:EXEC(?:UTE)?|PROCEDURE)\b",
    "variable": r"(?<!\w)@@?[A-Za-z_][\w$]*",
    "temp_table": r"(?<!\w)#{1,2}[A-Za-z_][\w$]*",
    "linked_server": r"\b(?:OPENQUERY|OPENROWSET|OPENDATASOURCE|SP_ADDLINKEDSERVER)\b",
    "agent": r"\b(?:SP_ADD_JOB|SP_ADD_JOBSTEP|SP_ADD_SCHEDULE|SP_START_JOB)\b",
    "collation": r"\bCOLLATE\b",
    "transaction": r"\b(?:TRANSACTION|TRAN|XACT_ABORT|XACT_STATE|SAVEPOINT)\b",
    "authentication": r"\b(?:LOGIN|EXECUTE\s+AS|IMPERSONATE)\b",
    "mssql_type": r"\b(?:NVARCHAR|NCHAR|DATETIME2|DATETIMEOFFSET|UNIQUEIDENTIFIER|TINYINT|VARBINARY|SQL_VARIANT|ROWVERSION|SMALLMONEY)\b",
}

@dataclass(frozen=True)
class Batch:
    line: int
    repeat: int
    sql: str

def mask(sql: str) -> str:
    """Replace quoted strings, quoted identifiers and comments, preserving offsets."""
    result = list(sql)
    i = 0
    while i < len(sql):
        start = i
        if sql.startswith("--", i):
            end = sql.find("\n", i)
            i = len(sql) if end < 0 else end
        elif sql.startswith("/*", i):
            depth = 1
            i += 2
            while i < len(sql) and depth:
                if sql.startswith("/*", i):
                    depth += 1
                    i += 2
                elif sql.startswith("*/", i):
                    depth -= 1
                    i += 2
                else:
                    i += 1
            if depth:
                raise ValueError("unterminated block comment")
        elif sql[i] in "'\"[":
            close = "]" if sql[i] == "[" else sql[i]
            i += 1
            while i < len(sql):
                if sql[i] == close:
                    if i + 1 < len(sql) and sql[i + 1] == close:
                        i += 2
                        continue
                    i += 1
                    break
                i += 1
            else:
                raise ValueError("unterminated quoted token")
        else:
            i += 1
            continue
        for j in range(start, i):
            if result[j] not in "\r\n":
                result[j] = " "
    return "".join(result)

def split_batches(sql: str) -> list[Batch]:
    masked = mask(sql)
    lines = sql.splitlines(keepends=True)
    visible = masked.splitlines(keepends=True)
    batches = []
    pending = []
    line_start = 1
    for number, (raw, code) in enumerate(zip(lines, visible), 1):
        # Check the raw line AND the unquoted/uncommented text.
        match = GO.fullmatch(raw.rstrip("\r\n"))
        if match and GO.fullmatch(code.rstrip("\r\n")):
            repeat = int(match.group(1) or "1")
            if repeat < 1 or repeat > 10000:
                raise ValueError(f"invalid GO repeat count on line {number}")
            if any(part.strip() for part in pending):
                batches.append(Batch(line_start, repeat, "".join(pending)))
            pending.clear()
            line_start = number + 1
        else:
            pending.append(raw)
    if any(part.strip() for part in pending):
        batches.append(Batch(line_start, 1, "".join(pending)))
    return batches

def inspect(sql: str) -> dict:
    code = mask(sql)
    reports = []
    for category, pattern in PATTERNS.items():
        matches = sorted({code.count("\n", 0, m.start()) + 1
                          for m in re.finditer(pattern, code, re.I)})
        if matches:
            reports.append({"feature": category, "lines": matches})
    batches = split_batches(sql)
    return {"mode": "heuristic_offline_inventory", "batch_count": len(batches),
            "batches": [{"line": b.line, "repeat": b.repeat} for b in batches],
            "features": reports}

def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("script", type=Path)
    parser.add_argument("--encoding", default="utf-8-sig")
    args = parser.parse_args()
    try:
        print(json.dumps(inspect(args.script.read_text(encoding=args.encoding)), indent=2))
    except (OSError, ValueError) as exc:
        parser.exit(2, f"inventory failed: {exc}\n")

if __name__ == "__main__":
    main()
