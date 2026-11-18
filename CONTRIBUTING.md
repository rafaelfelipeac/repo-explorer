# Contributing

This project favors small, reviewable changes that preserve its educational purpose.

1. Read `AGENTS.md` and the specifications relevant to the change.
2. Discuss or document intentional cross-platform behavior changes in `specs/` first.
3. Keep platform implementation changes inside their native project unless shared documentation also changes.
4. Add tests for meaningful behavior and failure paths.
5. Update public documentation and ADRs when decisions change.
6. Run the applicable platform checks once those projects are initialized.

For Android changes, follow the [feature packaging and Compose conventions](docs/architecture/android.md#package-boundaries).

Do not commit credentials, tokens, local environment files, derived build products, personal learning notes, or proprietary material. iOS work must stay within the explicitly requested milestone.
