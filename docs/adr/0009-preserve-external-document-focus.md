# ADR 0009: Preserve Focus After Opening an External Document

## Status

Accepted.

## Context

Report settings close after a document is opened in an external application.
The ordinary child-window close protocol explicitly focuses the parent, which
can cover the document that the user just opened.

## Decision

Use the same child-window lifecycle, including close guards, descendant hiding,
and visibility notification before native hide. For a successful external
report open only, do not explicitly activate the parent after hiding the
settings window. Other ordinary closes continue to activate the parent.

## Consequences

- The coordinator still clears modal blocking and the child engine is reused.
- The operating system controls foreground focus; verify actual focus behaviour
  with native smoke tests on Windows and macOS.
- A failed report open leaves the settings window visible.
