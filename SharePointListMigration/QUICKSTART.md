# Quick Start Guide

## 5-Minute Setup

### 1. Prerequisites Check (2 min)
```powershell
# Verify PowerShell version
$PSVersionTable.PSVersion

# Install PnP PowerShell (if needed)
Install-Module PnP.PowerShell -Force -AllowClobber -Scope CurrentUser
```

### 2. Prepare Certificates (2 min)
```powershell
# Navigate to project
cd ./SharePointListMigration

# Copy your certificates to the certs folder
# - sourceCert.pfx
# - destCert.pfx
# Or generate test certificates (see README.md for full instructions)
```

### 3. Update Configuration (1 min)
```powershell
# Edit config.json with your details:
# - SourceTenantId
# - SourceClientId
# - DestinationTenantId
# - DestinationClientId
# - Site URLs
# - List names
# - Certificate passwords

notepad config.json
```

### 4. Test with Dry-Run (0 min)
```powershell
# This shows what would happen without making changes
.\Migrate-List.ps1 -ConfigPath ./config.json -DryRun

# Review the logs
Get-Content ./logs/Migration_*.log | Select-Object -Last 50
```

### 5. Run Migration
```powershell
# Execute the full migration
.\Migrate-List.ps1 -ConfigPath ./config.json

# Monitor progress in logs
Get-Content -Path ./logs/Migration_*.log -Wait
```

## Phase-by-Phase Execution

### Phase 1: Export Only
```powershell
.\Migrate-List.ps1 -ConfigPath ./config.json -SkipCreate -SkipImport
# Output: ./output/ListDefinition.csv, ListColumns.csv, ListItems.csv
```

### Phase 2: Create List (after export)
```powershell
.\Migrate-List.ps1 -ConfigPath ./config.json -SkipExport -SkipImport
```

### Phase 3: Import Items (after create)
```powershell
.\Migrate-List.ps1 -ConfigPath ./config.json -SkipExport -SkipCreate
```

## Verification Checklist

After migration, verify:
- [ ] List exists in destination site
- [ ] Column names match source
- [ ] Item count matches source (check logs)
- [ ] No ERROR entries in log file
- [ ] Attachments imported (if enabled)

## Troubleshooting Quick Tips

| Issue | Solution |
|-------|----------|
| Certificate not found | Check `certs/` folder, verify path in config.json |
| Connection denied | Verify app has Sites.FullControl.All permission |
| List not found | Check exact list name (case-sensitive) |
| Items not importing | Reduce BatchSize to 100, review field types |
| Slow performance | Increase PageSize and BatchSize |

## Next Steps

1. **Monitor during execution** - Watch logs for any warnings
2. **Validate destination** - Manually verify a few items in SharePoint
3. **Adjust configuration** - Fine-tune BatchSize for your data
4. **Run on production** - After successful test migration

## Important Reminders

⚠️ **Always run `-DryRun` first!**
```powershell
.\Migrate-List.ps1 -ConfigPath ./config.json -DryRun
```

✅ **Check logs for errors:**
```powershell
Get-Content ./logs/Migration_*.log | Where-Object {$_ -match "ERROR|WARNING"}
```

🔒 **Keep credentials secure:**
- Never commit config.json to version control
- Store certificates with restricted NTFS permissions
- Rotate certificates periodically

---

For detailed information, see README.md
