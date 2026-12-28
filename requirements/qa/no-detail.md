# Rows with no requirement detail, and why

- SC-001: Layout and moves only. Patch 0001 only removes @main; patch 0008 only hands SC-012 a way to open the conversation list. The entry from a notice is RD-77.
- SC-013: A move only. The list it opens, SC-003, is on the NF-4 tour of the screens.
- SC-014: A move only.
- SC-016: A move only.
- SC-019: A move that only opens search.
- SC-020: Only opens SC-021.
- SC-021: Upstream as is: it only filters on archived == true.
- SC-037: Upstream as is. Patches 0003 and 0014 change only the wording, which NF-1 and NF-3 watch.
- SC-039: Upstream as is. Patches 0003 and 0004 change only the wording.
- SC-040: Upstream as is. Patch 0004 changes only the wording.
- SC-044: Upstream as is. AMATE changes nothing here.
- SC-045: Upstream as is. Patch 0003 changes only the wording.
- ST-008: An entry for the UI tests inside #if DEBUG only; it is not in a Release build (Amate/AmateApp.swift).
- T-01-1: Setup outside the app. The steps after it belong to T-01-2 (A-001).
