# 🚀 SharePoint List Migration Tool - Start Here

## Welcome! 👋

This is a complete, production-ready PowerShell solution for migrating SharePoint Online lists between Microsoft 365 tenants.

---

## ⚡ Quick Links

| Document | Purpose | Read Time |
|----------|---------|-----------|
| **[QUICKSTART.md](./QUICKSTART.md)** | Get started in 5 minutes | ⏱️ 5 min |
| **[README.md](./README.md)** | Complete documentation | 📖 20 min |
| **[DELIVERABLES.md](./DELIVERABLES.md)** | What's included & checklist | 📋 10 min |

---

## 🎯 What This Tool Does

✅ **Exports** list structure, columns, items, and attachments from source  
✅ **Migrates** to destination tenant with full fidelity  
✅ **Creates** matching list structure automatically  
✅ **Imports** all items with proper values  
✅ **Uploads** attachments to recreated items  

---

## 🚀 Three-Step Start

### Step 1: Prepare (15 minutes)
```powershell
# 1. Read this file + QUICKSTART.md
# 2. Update config.json with your tenant details
# 3. Place certificates in ./certs/ folder
# 4. Run certificate test
.\Test-Certificate.ps1
```

### Step 2: Validate (5 minutes)
```powershell
# Test without making changes (DRY RUN)
.\Migrate-List.ps1 -ConfigPath ./config.json -DryRun

# Review ./logs/Migration_*.log for any issues
```

### Step 3: Migrate (varies by list size)
```powershell
# Run actual migration
.\Migrate-List.ps1 -ConfigPath ./config.json

# Check ./output/ for exported data
# Check ./logs/ for detailed execution log
```

---

## 📂 Project Files

### Main Scripts
- **`Migrate-List.ps1`** ← **RUN THIS** (master orchestration script)
- **`Test-Certificate.ps1`** - Validate setup before migration

### Documentation
- **`README.md`** - Complete guide (certificate setup, troubleshooting, etc.)
- **`QUICKSTART.md`** - 5-minute quick start
- **`DELIVERABLES.md`** - Project summary & checklist

### Configuration
- **`config.json`** - Edit this with your tenant/list details

### Modules (in `./modules/`)
- Connection modules (source & destination auth)
- Export modules (list structure, columns, items, attachments)
- Creation modules (recreate list and fields)
- Import modules (import items and attachments)
- Logger utility (timestamps and error logging)

### Storage Folders
- **`./certs/`** - PUT YOUR CERTIFICATES HERE
- **`./logs/`** - Migration logs (auto-created)
- **`./output/`** - Exported data & attachments (auto-created)

---

## 🔑 Key Features

| Feature | Description |
|---------|-------------|
| 🔐 **Secure Auth** | Certificate-based (no passwords in code) |
| 🔄 **Idempotent** | Safe to rerun - won't duplicate data |
| 🎯 **Dry-Run** | Test without making changes |
| 📊 **Batch Processing** | Fast import (configurable batch size) |
| 📝 **Logging** | Detailed logs with timestamps |
| ⚙️ **Phase Control** | Skip export/create/import as needed |
| ✅ **Validation** | Strong input checking & error handling |

---

## 📋 Prerequisites

- **PowerShell 7+**
- **PnP PowerShell module** (install with: `Install-Module PnP.PowerShell`)
- **Azure AD apps** registered in both tenants
- **Certificates** (.pfx files) for authentication

**⚠️ Need help with certificates and Azure AD setup?**  
→ See **[README.md](./README.md)** section "🔐 Azure AD App Registration & Certificate Setup"

---

## 🎬 Usage Examples

### 1. Test Your Setup
```powershell
.\Test-Certificate.ps1 -ConfigPath ./config.json
```
Validates certificates, config, and connectivity.

### 2. Dry Run (Recommended First!)
```powershell
.\Migrate-List.ps1 -ConfigPath ./config.json -DryRun
```
Shows what would happen without making changes.

### 3. Full Migration
```powershell
.\Migrate-List.ps1 -ConfigPath ./config.json
```
Exports, creates list, imports items.

### 4. Export Only
```powershell
.\Migrate-List.ps1 -ConfigPath ./config.json -SkipCreate -SkipImport
```
Just exports data to ./output/ folder.

### 5. Import Existing Export
```powershell
.\Migrate-List.ps1 -ConfigPath ./config.json -SkipExport
```
Reuses previous export to create list and import items.

---

## 🛠️ Configuration

### Edit `config.json`

```json
{
  "SourceTenantId": "YOUR_SOURCE_TENANT_ID",
  "SourceClientId": "YOUR_SOURCE_APP_ID",
  "SourceCertPath": "./certs/sourceCert.pfx",
  "SourceCertPassword": "YOUR_CERT_PASSWORD",
  "SourceSiteUrl": "https://source.sharepoint.com/sites/YourSite",
  "SourceListName": "YourList",
  "DestinationTenantId": "YOUR_DEST_TENANT_ID",
  "DestinationClientId": "YOUR_DEST_APP_ID",
  "DestinationCertPath": "./certs/destCert.pfx",
  "DestinationCertPassword": "YOUR_CERT_PASSWORD",
  "DestinationSiteUrl": "https://destination.sharepoint.com/sites/YourSite",
  "DestinationListName": "YourList"
}
```

**Don't have Azure AD apps and certificates?**  
→ Follow steps in [README.md](./README.md) to create them

---

## 📊 What You Get

### Output Files
- **`ListDefinition.csv`** - List structure metadata
- **`ListColumns.csv`** - Field definitions  
- **`ListItems.csv`** - All list items
- **`attachments/`** - Downloaded attachment files
- **`Migration_*.log`** - Detailed execution logs

---

## ❓ Help & Troubleshooting

### Common Issues

| Problem | Solution |
|---------|----------|
| Certificate not found | Ensure .pfx file exists in `./certs/` |
| Connection fails | Run `.\Test-Certificate.ps1` for details |
| List not found | Verify exact list name in config.json |
| Items won't import | Try reducing BatchSize to 100 |

**More help?** → See [README.md](./README.md) Troubleshooting section

---

## ✨ Next Steps

1. **Read** [QUICKSTART.md](./QUICKSTART.md) (5 min)
2. **Setup** Azure AD apps & certificates (see [README.md](./README.md))
3. **Configure** `config.json` with your details
4. **Test** with `.\Test-Certificate.ps1`
5. **Dry-Run** with `.\Migrate-List.ps1 -DryRun`
6. **Execute** with `.\Migrate-List.ps1`

---

## 🎓 Learning Resources

- **First time?** → Start with [QUICKSTART.md](./QUICKSTART.md)
- **Need details?** → Read [README.md](./README.md)
- **What's included?** → Check [DELIVERABLES.md](./DELIVERABLES.md)
- **Have questions?** → See [README.md](./README.md) Troubleshooting

---

## 📌 Important Reminders

⚠️ **Always use `-DryRun` first!**
```powershell
.\Migrate-List.ps1 -ConfigPath ./config.json -DryRun
```

✅ **Keep credentials secure**
- Don't commit `config.json` to Git (see `.gitignore`)
- Store certificates with restricted permissions
- Rotate certificates periodically

🔒 **Use SecureString for passwords**
- Script handles this automatically
- Never type passwords in command line

---

## 🎉 You're Ready!

Everything is set up and ready to go. Follow the "Three-Step Start" above to begin your migration.

**Questions?** Check the [README.md](./README.md) or run `.\Test-Certificate.ps1` for diagnostics.

Happy migrating! 🚀
