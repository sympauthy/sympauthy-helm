# How the code is written

The rules a change is held to. Each is named `<subject>-standard.md` and holds one subject; the
`paths` globs in its frontmatter are what load it, so a standard reaches an agent when a file it
governs is read, through the symlink in `.claude/rules/`. A standard governing what is not in the
tree carries no `paths` and is named from `CLAUDE.md` instead. What each part of the chart does is
the other kind — [how the chart works](../design/index.md).

- **[Documentation standard](docs-standard.md)** — what holds of every document in `docs/`,
  whichever kind it is in: what it names, how it is kept true, and the mechanics.
- **[Standards standard](docs-standards-standard.md)** — how a rule here is written, what it states
  in place of the code that happens to follow it, and which part of a standard every repository
  shares.
- **[Design documentation standard](docs-design-standard.md)** — what a design document answers
  about the part it names, and what it leaves to the code, to the standards and to the FAQ.

These three are the [sdlc plugin](https://github.com/cyr62110/sdlc)'s, synced by its `bootstrap`
skill: only their `paths` and the text between their `<!-- local -->` markers are this repository's.

---

← [Documentation](../index.md)
