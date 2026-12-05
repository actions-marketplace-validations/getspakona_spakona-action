"""Turn a `spakona check --json` report into GitHub annotations on the lines it names.

Findings that failed the run become errors. Other findings on a call site become warnings, except
those on fields the code is seen not to read (endpoint_match_field_not_read), which would only be noise.
"""
import json
import os
import posixpath
import sys


def escape_data(value: str) -> str:
    return value.replace("%", "%25").replace("\r", "%0D").replace("\n", "%0A")


def escape_property(value: str) -> str:
    return escape_data(value).replace(":", "%3A").replace(",", "%2C")


def main(path: str) -> None:
    with open(path, encoding="utf-8") as handle:
        report = json.load(handle)
    # Annotations need repository-relative paths; spakona reports paths relative to the scanned root.
    workdir = os.environ.get("SPAKONA_WORKDIR", ".").strip() or "."
    failing = set((report.get("ci") or {}).get("failing") or [])
    emitted = 0
    for finding in report.get("findings") or []:
        references = finding.get("references") or []
        if finding.get("id") in failing:
            level = "error"
        elif finding.get("applicability") == "endpoint_match_field_not_read":
            continue
        else:
            level = "warning"
        title = f"spakona: {finding.get('method', '')} {finding.get('path', '')}".strip()
        message = f"{finding.get('detail', finding.get('rule', 'contract change'))} (finding {finding.get('id')})"
        for ref in references:
            if not ref.get("file"):
                continue
            file = posixpath.normpath(posixpath.join(workdir, ref["file"]))
            props = f"file={escape_property(file)}"
            if ref.get("line"):
                props += f",line={int(ref['line'])}"
            props += f",title={escape_property(title)}"
            print(f"::{level} {props}::{escape_data(message)}")
            emitted += 1
            if emitted >= 50:  # GitHub shows at most 10 per step anyway; the summary has the rest
                return


if __name__ == "__main__":
    main(sys.argv[1])
