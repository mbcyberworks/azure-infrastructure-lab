# Testplan en resultaten

Alle veertien tests zijn geslaagd. A01 en A04 controleren alleen de configuratie. A06 is een simulatie met IP flow verify. De andere tests laten zien dat iets echt werkt of echt geweigerd wordt.

| ID | Test | Resultaat | Bewijs |
| --- | --- | --- | --- |
| A01 | Azure Foundation | Geslaagd | [P01](../evidence/portal/P01-resourcegroup-tags.png) |
| A02 | Entra Reader | Geslaagd | [E06](../evidence/entra/E06-reader-geweigerd.png) |
| A03 | Entra Operator | Geslaagd | [E04](../evidence/entra/E04-rg-role-assignments.png), [E05](../evidence/entra/E05-check-access.png) |
| A04 | Subnetting | Geslaagd | [P09](../evidence/portal/P09-web-vm-overview.png), [P10](../evidence/portal/P10-app-vm-private-ip.png) |
| A05 | Web naar App | Geslaagd | [P11](../evidence/portal/P11-frontend-backend-test.png) |
| A06 | IP flow verify | Geslaagd | [P26](../evidence/portal/P26-network-watcher-effective-rules.png), [P26b](../evidence/portal/P26b-ip-flow-verify-deny.png) |
| A07 | Azure Storage | Geslaagd | [P13](../evidence/portal/P13-storage-account.png), [P14](../evidence/portal/P14-blob-container.png), [P28](../evidence/portal/P28-blob-shared-key-disabled.png) |
| A08 | Private Endpoint en DNS | Geslaagd | [P17](../evidence/portal/P17-private-dns-records-link.png), [P18](../evidence/portal/P18-internal-dns-blob-test.png), [P18b](../evidence/portal/P18b-connection-troubleshoot.png) |
| A09 | Managed Identity | Geslaagd | [E07](../evidence/entra/E07-vm-managed-identity.png), [E08](../evidence/entra/E08-blob-data-reader.png), [P18](../evidence/portal/P18-internal-dns-blob-test.png) |
| A10 | Externe storage-toegang | Geslaagd | [P19](../evidence/portal/P19-external-access-denied.png) |
| A11 | Monitoring | Geslaagd | [P20](../evidence/portal/P20-activitylog.png), [P21](../evidence/portal/P21-metrics-alert.png), [P22](../evidence/portal/P22-log-analytics-query.png) |
| A12 | Recovery | Geslaagd | [P23](../evidence/portal/P23-backup-policy-job.png), [P24](../evidence/portal/P24-restore-job-result.png), [P25](../evidence/portal/P25-restore-content-verify.png) |
| A13 | Troubleshooting | Geslaagd | [T01](../evidence/troubleshooting/T01-nsg-diagnose.png), [T02](../evidence/troubleshooting/T02-dns-diagnose.png), [T03](../evidence/troubleshooting/T03-rbac-diagnose.png), [T04](../evidence/troubleshooting/T04-vm-diagnose.png), [T05](../evidence/troubleshooting/T05-outbound-diagnose.png) |
| A14 | Key Vault | Geslaagd | [P29](../evidence/portal/P29-kv-config.png), [P30](../evidence/portal/P30-kv-read-from-vm.png), [P31](../evidence/portal/P31-kv-public-access-disabled.png), [P32](../evidence/portal/P32-kv-auditlog.png) |
