# SharePoint List Migration Tool

A complete, production-ready PowerShell solution for migrating SharePoint Online lists between Microsoft 365 tenants using certificate-based authentication.

## 🎯 Features

- **Full List Migration**: Structure, columns, items, and attachments
- **Certificate-Based Authentication**: Secure app-only principal authentication
- **Batch Processing**: Configurable batch sizes for performance optimization
- **Dry-Run Mode**: Test migrations without making changes
- **Comprehensive Logging**: All operations logged with timestamps and severity levels
- **Idempotent Operations**: Safe to rerun; handles existing lists and fields gracefully
- **Flexible Phases**: Skip export, creation, or import phases as needed
- **Error Handling**: Robust try-catch blocks with detailed error reporting

## 📋 Prerequisites

- **PowerShell 7+** (Windows, macOS, or Linux)
- **PnP PowerShell Module** (v2.0+)
- **Azure AD Application** with certificate-based authentication registered in both tenants
- **Certificates** (.pfx files) generated and available for both tenants
- **Appropriate Permissions**: Sites.FullControl on both source and destination SharePoint sites

## 🔐 Azure AD App Registration & Certificate Setup

### Step 1: Create Azure AD Applications

For each tenant (source and destination):

1. **Navigate to Azure Portal**
   - Go to https://portal.azure.com
   - Select your tenant
   - Navigate to Azure Active Directory → App Registrations

2. **Create New Application**
   - Click "New registration"
   - Name: `SharePoint-List-Migration-Source` (or `-Destination`)
   - Supported account types: "Accounts in this organizational directory only"
   - Click Register

3. **Note the Credentials**
   - Copy the **Application (Client) ID**
   - Copy the **Directory (Tenant) ID**
   - These will be used in `config.json`

### Step 2: Generate Self-Signed Certificates

Use PowerShell to create self-signed certificates for each app:

```powershell
# For Source Tenant
$cert = New-SelfSignedCertificate `
    -CertStoreLocation "cert:\CurrentUser\My" `
    -Subject "CN=SharePoint-Migration-Source" `
    -KeySpec KeyExchange `
    -FriendlyName "SharePoint List Migration Source"

Export-PfxCertificate -Cert $cert -FilePath ".\certs\sourceCert.pfx" -Password (ConvertTo-SecureString -String "P@ssw0rd!" -AsPlainText -Force)

# For Destination Tenant
$cert = New-SelfSignedCertificate `
    -CertStoreLocation "cert:\CurrentUser\My" `
    -Subject "CN=SharePoint-Migration-Destination" `
    -KeySpec KeyExchange `
    -FriendlyName "SharePoint List Migration Destination"

Export-PfxCertificate -Cert $cert -FilePath ".\certs\destCert.pfx" -Password (ConvertTo-SecureString -String "P@ssw0rd!" -AsPlainText -Force)

# For production, use stronger passwords and store certificates securely
```

### Step 3: Upload Certificate Public Keys to Azure AD

For each app registration:

1. **In Azure Portal**, go to your app registration
2. **Navigate to** Certificates & secrets
3. **Upload Certificate**
   - Click "Upload certificate"
   - Select the public certificate file (**.cer**)
   - Click Upload

To extract the public certificate:

```powershell
# Export public certificate from .pfx
$pfxPath = ".\certs\sourceCert.pfx"
$pfxPassword = ConvertTo-SecureString -String "P@ssw0rd!" -AsPlainText -Force
$cert = New-Object System.Security.Cryptography.X509Certificates.X509Certificate2($pfxPath, $pfxPassword)
Export-Certificate -Cert $cert -FilePath ".\certs\sourceCert.cer" -Type CERT -Force
```

### Step 4: Grant API Permissions

For each app registration:

1. **In Azure Portal**, go to your app registration
2. **Navigate to** API permissions
3. **Add a permission**
   - Click "Add a permission"
   - Select "Microsoft Graph"
   - Click "Application permissions"
   - Search for `Sites` and select **Sites.FullControl.All**
   - Click "Add permissions"
   - Click "Grant admin consent for [Tenant]"

4. **Grant SharePoint Tenant Admin Permissions**
   - In SharePoint Admin Center, go to API access
   - Approve the pending requests for your app
   - Grant access to **Sites.FullControl.All**

### Step 5: Verify Certificate Installation

Store the certificate files in the `./certs/` directory:

```
SharePointListMigration/
├── certs/
│   ├── sourceCert.pfx          # Source tenant certificate
│   ├── destCert.pfx            # Destination tenant certificate
│   ├── sourceCert.cer          # Source public key
│   └── destCert.cer            # Destination public key
```

## ⚙️ Configuration

### config.json

Update the configuration file with your specific details:

```json
{
  "SourceTenantId": "00000000-0000-0000-0000-000000000000",
  "SourceClientId": "00000000-0000-0000-0000-000000000000",
  "SourceCertPath": "./certs/sourceCert.pfx",
  "SourceCertPassword": "P@ssw0rd!",
  "SourceSiteUrl": "https://source.sharepoint.com/sites/YourSite",
  "SourceListName": "YourList",
  "DestinationTenantId": "00000000-0000-0000-0000-000000000000",
  "DestinationClientId": "00000000-0000-0000-0000-000000000000",
  "DestinationCertPath": "./certs/destCert.pfx",
  "DestinationCertPassword": "P@ssw0rd!",
  "DestinationSiteUrl": "https://destination.sharepoint.com/sites/YourSite",
  "DestinationListName": "YourList",
  "BatchSize": 500,
  "PageSize": 5000,
  "ExportAttachments": true,
  "ImportAttachments": true
}
```

**Field Descriptions:**
- **SourceTenantId**: Azure AD Tenant ID of source environment
- **SourceClientId**: Application ID of the source app registration
- **SourceCertPath**: Path to source certificate (.pfx file)
- **SourceCertPassword**: Password to decrypt source certificate
- **SourceSiteUrl**: Full URL of source SharePoint site
- **SourceListName**: Name of the list to migrate
- **DestinationTenantId**: Azure AD Tenant ID of destination environment
- **DestinationClientId**: Application ID of destination app registration
- **DestinationCertPath**: Path to destination certificate (.pfx file)
- **DestinationCertPassword**: Password to decrypt destination certificate
- **DestinationSiteUrl**: Full URL of destination SharePoint site
- **DestinationListName**: Name for the new list in destination
- **BatchSize**: Number of items to process in each batch (500-1000 recommended)
- **PageSize**: Items per page when retrieving from source (5000 max)
- **ExportAttachments**: Whether to export attachments (true/false)
- **ImportAttachments**: Whether to import attachments (true/false)

## 🚀 Usage

### Installation

1. **Install PnP PowerShell Module**
   ```powershell
   Install-Module PnP.PowerShell -Force -AllowClobber
   ```

2. **Clone or Download the Project**
   ```powershell
   cd SharePointListMigration
   ```

3. **Update Configuration**
   ```powershell
   # Edit config.json with your specific details
   notepad config.json
   ```

4. **Verify Certificates**
   ```powershell
   # Ensure certificate files exist
   Test-Path ./certs/sourceCert.pfx
   Test-Path ./certs/destCert.pfx
   ```

### Running the Migration

#### Dry-Run (Recommended First Step)
Test the migration without making any changes:

```powershell
cd SharePointListMigration
.\Migrate-List.ps1 -ConfigPath ./config.json -DryRun
```

**Output**: Review logs in `./logs/` directory to verify all operations.

#### Full Migration
Execute the complete migration:

```powershell
.\Migrate-List.ps1 -ConfigPath ./config.json
```

#### Phase-Specific Operations

**Export Only** (don't create or import):
```powershell
.\Migrate-List.ps1 -ConfigPath ./config.json -SkipCreate -SkipImport
```

**Create and Import Only** (reuse existing export):
```powershell
.\Migrate-List.ps1 -ConfigPath ./config.json -SkipExport
```

**Skip Attachment Migration**:
```powershell
.\Migrate-List.ps1 -ConfigPath ./config.json -SkipAttachments
```

**Combination Example** (export and create only, skip items and attachments):
```powershell
.\Migrate-List.ps1 -ConfigPath ./config.json -SkipImport -SkipAttachments -DryRun
```

## 📂 Project Structure

```
SharePointListMigration/
├── config.json                          # Configuration file (UPDATE THIS!)
├── Migrate-List.ps1                     # Master orchestration script
├── certs/                               # Certificate storage (ADD YOUR CERTIFICATES)
│   ├── sourceCert.pfx
│   └── destCert.pfx
├── modules/                             # PowerShell modules
│   ├── Initialize-Logger.ps1            # Logging utility
│   ├── Connect-SourceTenant.ps1         # Source tenant connection
│   ├── Connect-DestinationTenant.ps1    # Destination tenant connection
│   ├── Export-ListStructure.ps1         # Export list metadata
│   ├── Export-ListColumns.ps1           # Export field definitions
│   ├── Export-ListItems.ps1             # Export list items
│   ├── Export-Attachments.ps1           # Export attachments (optional)
│   ├── Create-List.ps1                  # Create destination list
│   ├── Create-Columns.ps1               # Create destination fields
│   ├── Import-ListItems.ps1             # Import items to destination
│   └── Import-Attachments.ps1           # Import attachments (optional)
├── output/                              # Migration artifacts
│   ├── ListDefinition.csv               # List structure export
│   ├── ListColumns.csv                  # Field definitions export
│   ├── ListItems.csv                    # Items export
│   └── attachments/                     # Attachment files
├── logs/                                # Migration logs
│   └── Migration_YYYYMMDD_HHMMSS.log    # Timestamped log files
└── README.md                            # This file
```

## 📊 Output Files

After migration, check the `./output/` directory:

### ListDefinition.csv
List structure metadata:
- ListId, ListName, ListDescription
- ListTemplate, ListUrl, ItemCount
- EnableVersioning, EnableMinorVersions

### ListColumns.csv
Field definitions:
- InternalName, Title, FieldType
- Required, Hidden, ReadOnly, Description
- Choices (for choice fields)
- LookupListId, LookupField (for lookup fields)

### ListItems.csv
Exported items with all field values

### AttachmentMetadata.csv
Attachment information and file locations

### Logs
Detailed logs with timestamps and severity levels

## 🐛 Troubleshooting

### Certificate Authentication Issues

**Error: "Certificate not found"**
- Verify certificate path in config.json
- Confirm .pfx file exists and is readable
- Check certificate password is correct

**Error: "Access denied" during connection**
- Verify app registration has Sites.FullControl.All permission
- Confirm admin consent was granted
- Check certificate is uploaded to Azure AD app
- Verify certificate CN matches the certificate uploaded to AD

### Connection Issues

**Error: "Unable to connect to tenant"**
```powershell
# Test certificate connection manually
Connect-PnPOnline -Url "https://your.sharepoint.com/sites/yoursite" `
    -ClientId "app-id" `
    -Tenant "tenant-id" `
    -CertificatePath "./certs/cert.pfx" `
    -CertificatePassword (ConvertTo-SecureString "P@ssw0rd!" -AsPlainText -Force)
```

**Error: "List not found"**
- Verify exact list name spelling (case-sensitive)
- Confirm user/app has access to list
- Check site URL is correct

### Import Issues

**Error: "Invalid field value"**
- Complex fields (lookup, user, choice) may need special handling
- Check ListColumns.csv for field types
- Review logs for specific field errors

**Items not importing:**
- Check BatchSize in config.json (try reducing from 500 to 100)
- Verify required fields have values
- Check field types match between source and destination

## 📝 Log Analysis

Logs are saved to `./logs/` with timestamps:

```
[2024-01-15 14:30:45] [INFO] Connecting to Source Tenant...
[2024-01-15 14:30:47] [SUCCESS] Connected to source tenant. Web Title: Project Site
[2024-01-15 14:30:48] [INFO] Exporting list structure for: Tasks
[2024-01-15 14:30:50] [SUCCESS] List structure exported to: output/ListDefinition.csv
[2024-01-15 14:30:51] [INFO] Exporting columns for list: Tasks
[2024-01-15 14:30:54] [SUCCESS] Exported 12 columns to: output/ListColumns.csv
```

View logs in real-time:
```powershell
Get-Content -Path ./logs/Migration_*.log -Wait
```

## 🔄 Idempotency

The scripts are designed to be idempotent (safe to rerun):

- **Existing lists**: Skips if destination list already exists
- **Existing fields**: Skips if field already exists in destination
- **Items**: Uses Add-PnPListItem which always creates new items
- **Attachments**: Updates existing attachments if re-run

## ⚠️ Important Notes

### Data Integrity
- Always run with `-DryRun` first to verify behavior
- Test with non-production lists before migrating critical data
- Backup source and destination lists before migration

### Performance
- Adjust `BatchSize` based on item complexity and network speed
- For large lists (>10,000 items), increase batch processing time
- Monitor logs for any warnings or errors

### Limitations
- Lookup fields to lists outside the current site may need manual configuration
- Version history is not migrated (only current versions)
- Workflows are not migrated
- Permissions are not migrated

### Security
- Store certificate passwords securely (consider using Azure Key Vault)
- Limit certificate file access with appropriate NTFS permissions
- Rotate certificates periodically
- Never commit config.json with real passwords to version control

## 🛠️ Advanced Configuration

### Custom Field Mapping
Modify `Create-Columns.ps1` to add custom field type handling:

```powershell
# Handle additional field types
if ($column.FieldType -eq "CustomType") {
    $fieldParams['CustomParameter'] = $value
}
```

### Filtering Items
Modify `Export-ListItems.ps1` to export specific items:

```powershell
$items = Get-PnPListItem -List $list -PageSize $PageSize -Filter "Status eq 'Active'"
```

### Batch Optimization
Adjust batch sizes in config.json based on item size and field complexity:

```json
{
  "BatchSize": 250,  // Smaller batches for complex items
  "PageSize": 1000   // Smaller page size for faster pagination
}
```

## 📞 Support

### Common Issues Quick Links
- **Certificate Errors**: See "Certificate Authentication Issues" section
- **Connection Errors**: See "Connection Issues" section
- **Import Failures**: See "Import Issues" section

### Debugging
1. Run with `-DryRun` to test without changes
2. Check log files in `./logs/` for detailed error messages
3. Review individual module scripts for specific function behavior
4. Test certificate authentication manually

### Module Testing
Test individual modules independently:

```powershell
# Load modules manually
. .\modules\Initialize-Logger.ps1
. .\modules\Connect-SourceTenant.ps1

Initialize-Logger -LogPath "./logs"
Connect-SourceTenant -TenantId "xxx" -ClientId "xxx" `
    -CertificatePath "./certs/cert.pfx" `
    -CertificatePassword (ConvertTo-SecureString "pass" -AsPlainText -Force) `
    -SiteUrl "https://site.sharepoint.com"
```

## 📄 License

This project is provided as-is for internal Microsoft 365 administration purposes.

## 🎉 Changelog

### v1.0.0
- Initial release
- Full list migration with structure, columns, items
- Certificate-based authentication
- Dry-run mode
- Batch processing
- Comprehensive logging
- Attachment migration support

---

**Last Updated**: January 2024
**PowerShell Version**: 7.0+
**PnP PowerShell Version**: 2.0+
