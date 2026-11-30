"""Prints the newest entry of lib/changelog.dart as Markdown bullet points."""
import re

text = open("lib/changelog.dart", encoding="utf-8").read()
start = text.index("ChangelogEntry(", text.index("changelog = ["))
end = text.index("]),", start)
entry = text[start:end]

# The bullet list starts at the first '[' of the entry.
items = entry[entry.index("[") + 1:]

# Dart string literals, single or double quoted.
literal = re.compile(r"'((?:\\.|[^'\\])*)'|\"((?:\\.|[^\"\\])*)\"")

bullets, current, last_end = [], None, None
for m in literal.finditer(items):
    value = (m.group(1) if m.group(1) is not None else m.group(2))
    value = value.replace("\\'", "'").replace('\\"', '"')
    between = items[last_end:m.start()] if last_end is not None else ""
    # Literals next to each other (only spaces/newlines between) are one string.
    if current is not None and between.strip() == "":
        current += value
    else:
        if current is not None:
            bullets.append(current)
        current = value
    last_end = m.end()
if current is not None:
    bullets.append(current)

print("## What's new\n")
for b in bullets:
    print(f"- {b}")
print("\nDownload the `.apk` file below on your Android phone and open it to install.")
