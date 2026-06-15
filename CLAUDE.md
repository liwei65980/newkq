# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

考勤数据处理工具 — a single-file browser-based HTML application that processes employee attendance (打卡) records. Users upload a source Excel file (employee punch times) and a blank template Excel file, and the tool calculates normal work hours (正常上班) and overtime (平时加班) per employee per day, then outputs a filled result file for download.

## How to Run / Develop

Open `考勤工具.html` directly in a browser (double-click). No build step, no server needed. The only dependency is SheetJS loaded via CDN:

```
https://cdn.sheetjs.com/xlsx-0.20.1/package/dist/xlsx.full.min.js
```

The active working file is `考勤工具.html`. `考勤工具 - 副本.html` is a backup/copy with minor variations (e.g., `cellStyles: true` on source read, fewer DEBUG logs).

## Requirements Documents

- `需求整理.md` — 9 confirmed requirement points (deduplication, morning/afternoon split, holiday/overtime rules, matching logic, etc.)
- `整理.md` — Initial workflow description: input/output files, matching rules, overtime calculation rules, rounding rules
- `需求2.md` — Latest batch of change requests and bug reports (see "Pending Issues" below)
- `debugger.md` — Output log from a successful run (17 employees, 1408 records processed)

## Architecture (Single-File, ~677 lines)

All logic lives in `考勤工具.html` inside a single `<script>` block backed by the global `XLSX` (SheetJS). There are two main phases:

### Phase A: Parsing

1. **`parseSourceData()`** — Reads the first sheet of `sourceWB`, expects columns `考勤号码`, `姓名`, `出勤时间`. Groups punch records into `Map<employeeId, { id, name, days: Map<"M-D", totalMinutes[]> }>`.

2. **`parseTemplate()`** — Reads the first sheet of `templateWB` via `header: 1` (array-of-arrays). Row index 2 (3rd row) is the date header — each cell is parsed as either an Excel serial number or a `"M月D日"` string. Every date occupies 2 columns: `normalCol` (正常上班) and `overtimeCol` (平时加班, col+1). Employee data starts at row index 5 (6th row), identified by column indices: 序号=0, 工号=1, 姓名=2.

### Phase B: Matching & Calculation

3. **Matching** — Primary: `工号 ↔ 考勤号码`. Fallback: name matching via a `nameIndex` (built from source data). If a name matches but the 工号 doesn't, it still pairs them. Matched source keys are tracked in a `Set` to avoid double-matching.

4. **`calcDay(punches)`** — Core attendance algorithm for a single employee on a single day:
   - Split punches at 12:00 (noon) into morning/afternoon
   - ≥1 morning punch → 4h normal; ≥1 afternoon punch → 4h normal; both → 8h normal
   - Overtime: only when `normal === 8` (full day)
     - Earliest punch rounded **up** to nearest 0.5h: `ceilToHalf()` (7:50→8:00, 8:10→8:30)
     - Latest punch rounded **down** to nearest 0.5h: `floorToHalf()` (18:20→18:00, 19:50→19:30)
     - Interval = (adjustedEnd - adjustedStart) / 60 hours
     - If interval > 9.5h → overtime = `roundOvertime(interval - 9)`, where the -9 represents 8h work + 1h lunch break
   - `roundOvertime(hours)`: fraction ≥0.5 → floor+0.5, fraction <0.5 → floor

5. **`safeWriteCell()`** — Preserves template cell styling (`.s`, `.z`) when writing values. Column styles are pre-cached from existing data cells via `getColumnStyle()`.

6. **Output** — Before writing, the original `!ref`, `!merges`, `!cols`, `!rows` are saved and restored after filling, to prevent SheetJS from cropping empty rows/columns.

### Utility Functions

| Function | Behavior |
|---|---|
| `parseTime(rawValue)` | Handles both Excel serial numbers (>40000) and `"YYYY/M/D H:mm"` strings |
| `ceilToHalf(minutes)` | Round up to nearest 30min (for start-of-day punch) |
| `floorToHalf(minutes)` | Round down to nearest 30min (for end-of-day punch) |
| `roundOvertime(hours)` | Fraction ≥0.5 → +0.5, else truncate |
| `getColumnStyle(sheet, col, ...)` | Sample cell styles from a column's data rows |
| `safeWriteCell(sheet, row, col, value, cache)` | Write while preserving/ inheriting cell format |

## Edge Cases Handled

- **Duplicate/extra punches**: All punches for a day are collected, only earliest and latest matter for overtime
- **Partial day**: If only morning or only afternoon punches exist → 4h normal, no overtime
- **No punches for a day**: Returns `{ normal: null, overtime: null }`, cell left empty
- **Source employees not in template**: Currently **ignored** (per `整理.md` #9), but `需求2.md` #1 requests appending them instead
- **Template employees not in source**: Left unfilled (empty cells)
- **Holiday/free overtime records**: Ignored — only `考勤号码`, `姓名`, `出勤时间` columns are used

## Pending Issues (from `需求2.md`)

1. **Date header format** — Excel serial numbers (46113) appearing instead of formatted dates in output. Need to write date cells with proper number format (`z`) instead of raw numbers.
2. **Overtime algorithm refinement** — Department-specific schedules (e.g., 仓储 8:00-17:00). Current algorithm is schedule-agnostic (uses earliest/latest punch regardless), which may already handle this. Needs verification with actual data.
3. **Template formatting preservation** — Partial fix applied (saving/restoring `!ref`, `!merges`, `!cols`, `!rows`). May need more work for cell-level formatting.
4. **Double-click file upload** — User reports needing two clicks to trigger file selection. Likely related to how the hidden `<input>` is triggered via `<label>`.
5. **Append unmatched source employees** — Changed from "ignore" to "append to template bottom". Requires adding new rows to the template sheet with matching format.
6. **`cellStyles: true`** — The copy version has this on source read; the main version does not. Should be added to preserve source formatting during any processing.

## Data Files (for testing)

These paths are referenced in requirements and logs — they live outside this repo:

| File | Path |
|---|---|
| Source (办公室后勤) | `D:\刘伟\code\newkq\数据\4保安队.xls` |
| Template (办公室成品) | `D:\刘伟\code\newkq\数据\4月模板.xls` |
| Result sample | `D:\刘伟\成品素材\考勤结果_2026-06-12.xlsx` |

