# Obsidian Maintenance Checklist & Best Practices

> Reference guide for vault maintenance routines. Companion to `obsidian-maintain` skill v2.0.0.

---

## Weekly Maintenance Checklist

Run every Sunday (or preferred day):

### 1. Inbox Cleanup

- [ ] Scan `0-Inbox` for notes older than 7 days
- [ ] Review classification suggestions (project / knowledge / resource / trash)
- [ ] Execute moves or deletions
- [ ] Verify no `#重要` or `#保留` tagged notes were moved

**Classification Rules:**

| Content Pattern | Category | Target Path |
|----------------|----------|-------------|
| TODO / tasks / deadlines | project | `1-Projects/` |
| learning / research / notes | knowledge | `Zettelkasten/Fleeting-Notes/` |
| resources / references / URLs | resource | `3-Resources/` |
| temp / test files | trash | DELETE |
| everything else | unknown | `4-Archives/` |

**Exclude Tags:** Notes with `#重要` or `#保留` are never auto-moved.

### 2. Project Archival

- [ ] Scan `1-Projects` for `status: completed` or `status: done`
- [ ] Verify completed_date > 30 days ago
- [ ] Check 100% task completion as secondary signal
- [ ] Confirm archival target: `4-Archives/YYYY/<project-name>`
- [ ] Update properties: `archived_date`, `status: archived`

### 3. Broken Link Detection

- [ ] Run full vault wikilink scan
- [ ] Review broken links (links pointing to non-existent notes)
- [ ] For each broken link, choose:
  - **Replace** with similar note (check similarity score)
  - **Delete** the link
  - **Create** a stub note
  - **Skip** for manual review
- [ ] Re-scan to verify fixes

**Excluded Paths:** `Templates/`, `Configs/`, `.trash/`

### 4. Health Report

- [ ] Generate report to `Configs/Reports/health-report-YYYY-MM-DD.md`
- [ ] Review health score and trend
- [ ] Address high-priority items first

---

## Monthly Maintenance Checklist

Run on the 1st of each month:

- [ ] Deep inbox cleanup (30-day threshold)
- [ ] Deep project archival (90-day threshold)
- [ ] Full broken link scan
- [ ] Generate health report and compare with previous month
- [ ] Review and prune unused tags
- [ ] Run full vault backup
- [ ] Update tag statistics

---

## Health Score Algorithm

Score starts at 100, penalties are deducted:

| Factor | Penalty | Max Penalty |
|--------|---------|-------------|
| Low avg connectivity (<2) | -10 per unit below 2 | -30 |
| Island notes (no connections) | -2 each | -30 |
| Broken links | -3 each | -20 |
| Untagged notes | -0.5 each | -20 |

**Score Thresholds:**

| Score | Status | Action |
|-------|--------|--------|
| 80-100 | Healthy | Routine maintenance |
| 60-79 | Needs attention | Address high-priority items |
| 40-59 | Unhealthy | Focused cleanup required |
| 0-39 | Critical | Full audit recommended |

---

## Configuration Reference

### Environment Variables

| Variable | Default | Description |
|----------|---------|-------------|
| `INBOX_CLEANUP_DAYS` | 7 | Age threshold for inbox cleanup |
| `INBOX_EXCLUDE_TAGS` | `重要,保留` | Tags that prevent auto-move |
| `PROJECT_ARCHIVE_DAYS` | 30 | Days after completion to archive |
| `LINK_SIMILARITY_THRESHOLD` | 70 | Minimum similarity for link fix suggestions |
| `REPORT_OUTPUT_PATH` | `Configs/Reports/` | Health report output directory |
| `EXCLUDE_PATHS` | `Templates/,Configs/,.trash/` | Paths excluded from scans |

### Cron Schedule

```bash
# Weekly maintenance: Sunday 20:00
0 20 * * 0 /path/to/maintenance.sh weekly

# Monthly maintenance: 1st of month 10:00
0 10 1 * * /path/to/maintenance.sh monthly

# Daily link check: 08:00
0 8 * * * /path/to/maintenance.sh links
```

### HotPlex Integration

```yaml
internal/cron:
  jobs:
    - name: "Weekly Vault Maintenance"
      schedule: "0 20 * * 0"
      command: "obsidian-maintain weekly"

    - name: "Monthly Vault Maintenance"
      schedule: "0 10 1 * *"
      command: "obsidian-maintain monthly"
```

---

## Best Practices

### Inbox Hygiene

1. Process inbox at least weekly to prevent accumulation
2. Use `#重要` tag for notes that must stay in inbox
3. Classify before moving -- wrong location is worse than inbox
4. When in doubt, archive rather than delete

### Project Lifecycle

1. Set `status: active` when creating projects
2. Add `completed_date` when marking `status: done`
3. Let projects settle for 30 days before archiving
4. Archive path includes year: `4-Archives/2026/<name>`

### Link Maintenance

1. Fix broken links promptly -- they decay over time
2. Use similarity search before creating stub notes
3. Prefer replacing with existing notes over creating new ones
4. Check backlinks before deleting any note

### Performance Tips

- For large vaults (>1000 notes), run link checks incrementally
- Use `--modified-since` to scan only recently changed notes
- Run heavy tasks (full scan, health report) during off-hours
- Monthly deep scans are sufficient for most vaults
