"""Packs the three flows, their connection references and environment variables
into an importable, unmanaged Power Platform solution. Run: python3 solution/build_solution.py"""
import json, uuid, zipfile, pathlib
from xml.sax.saxutils import escape, quoteattr
R=pathlib.Path(__file__).resolve().parent.parent
VER="1.0.1.0"; NS=uuid.UUID("5b6f7c1e-0d0c-4c59-9f0e-6c6363303031")
FLOWS=[("01-Nightly-Licence-Sync","LCC 01 Nightly Licence Sync"),("02-Renewal-Watch","LCC 02 Renewal Watch"),("03-Weekly-Renewal-Digest","LCC 03 Weekly Renewal Digest")]
CONNS=[("shared_sharepointonline","LCC SharePoint"),("shared_teams","LCC Teams"),("shared_office365","LCC Outlook"),("shared_commondataserviceforapps","LCC Dataverse")]
VARS=[("lcc_SiteUrl","LCC Site URL",0,"SharePoint site that holds the lists"),("lcc_TenantId","LCC Tenant ID",0,"Entra tenant ID"),("lcc_ClientId","LCC Client ID",0,"App registration client ID"),
("lcc_ClientSecret","LCC Client Secret",5,"Azure Key Vault reference: /subscriptions/ID/resourceGroups/NAME/providers/Microsoft.KeyVault/vaults/NAME/secrets/NAME"),
("lcc_EscalationEmail","LCC Escalation Email",0,"Gets the at-risk emails"),("lcc_TeamsGroupId","LCC Teams Group ID",0,"Team for the alert cards"),("lcc_TeamsChannelId","LCC Teams Channel ID",0,"Channel for the alert cards"),("lcc_DigestRecipients","LCC Digest Recipients",0,"Emails separated by semicolons")]
H='<?xml version="1.0" encoding="utf-8"?>\n'
files={}; wf=""; roots=""
for f,name in FLOWS:
    g=str(uuid.uuid5(NS,f)); d=json.loads((R/"power-automate/flows"/(f+".json")).read_text())
    d["properties"].setdefault("templateName","")
    path=f"Workflows/{f.replace('-','')}-{g.upper()}.json"; files[path]=json.dumps(d,indent=2)
    roots+=f'<RootComponent type="29" id="{{{g}}}" behavior="0" />'
    wf+=f'''<Workflow WorkflowId="{{{g}}}" Name={quoteattr(name)}><JsonFileName>/{path}</JsonFileName><Type>1</Type><Subprocess>0</Subprocess><Category>5</Category><Mode>0</Mode><Scope>4</Scope><OnDemand>0</OnDemand><TriggerOnCreate>0</TriggerOnCreate><TriggerOnDelete>0</TriggerOnDelete><AsyncAutodelete>0</AsyncAutodelete><SyncWorkflowLogOnFailure>0</SyncWorkflowLogOnFailure><StateCode>0</StateCode><StatusCode>1</StatusCode><RunAs>1</RunAs><IsTransacted>1</IsTransacted><IntroducedVersion>{VER}</IntroducedVersion><IsCustomizable>1</IsCustomizable><BusinessProcessType>0</BusinessProcessType><IsCustomProcessingStepAllowedForOtherPublishers>1</IsCustomProcessingStepAllowedForOtherPublishers><PrimaryEntity>none</PrimaryEntity><LocalizedNames><LocalizedName languagecode="1033" description={quoteattr(name)} /></LocalizedNames></Workflow>'''
cr="".join(f'<connectionreference connectionreferencelogicalname="lcc_{a}"><connectionreferencedisplayname>{n}</connectionreferencedisplayname><connectorid>/providers/Microsoft.PowerApps/apis/{a}</connectorid><iscustomizable>1</iscustomizable><statecode>0</statecode><statuscode>1</statuscode></connectionreference>' for a,n in CONNS)
for s,n,t,desc in VARS:
    roots+=f'<RootComponent type="380" schemaName="{s}" behavior="0" />'
    files[f"environmentvariabledefinitions/{s}/environmentvariabledefinition.xml"]=f'<environmentvariabledefinition schemaname="{s}"><description default={quoteattr(desc)}><label description={quoteattr(desc)} languagecode="1033" /></description><displayname default={quoteattr(n)}><label description={quoteattr(n)} languagecode="1033" /></displayname><introducedversion>{VER}</introducedversion><iscustomizable>1</iscustomizable><isrequired>0</isrequired><secretstore>0</secretstore><type>{100000000+t}</type></environmentvariabledefinition>'
XSI='xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"'
files["customizations.xml"]=H+f'<ImportExportXml {XSI}><Entities /><Roles /><Workflows>{wf}</Workflows><FieldSecurityProfiles /><Templates /><EntityMaps /><EntityRelationships /><OrganizationSettings /><optionsets /><CustomControls /><EntityDataProviders /><connectionreferences>{cr}</connectionreferences><Languages><Language>1033</Language></Languages></ImportExportXml>'
nil="".join(f'<{x} xsi:nil="true"></{x}>' for x in ("EMailAddress","SupportingWebsiteUrl"))
def addr(i):
    return f'<Address><AddressNumber>{i}</AddressNumber><AddressTypeCode>1</AddressTypeCode><ShippingMethodCode>1</ShippingMethodCode></Address>'
files["solution.xml"]=H+f'<ImportExportXml version="9.2.0.0" SolutionPackageVersion="9.2" languagecode="1033" generatedBy="CrmLive" {XSI}><SolutionManifest><UniqueName>M365LicenceCommandCentre</UniqueName><LocalizedNames><LocalizedName description="M365 Licence Command Centre" languagecode="1033" /></LocalizedNames><Descriptions /><Version>{VER}</Version><Managed>0</Managed><Publisher><UniqueName>mindlablcc</UniqueName><LocalizedNames><LocalizedName description="Mindlab Systems" languagecode="1033" /></LocalizedNames><Descriptions />{nil}<CustomizationPrefix>lcc</CustomizationPrefix><CustomizationOptionValuePrefix>48210</CustomizationOptionValuePrefix><Addresses>{addr(1)}{addr(2)}</Addresses></Publisher><RootComponents>{roots}</RootComponents><MissingDependencies /></SolutionManifest></ImportExportXml>'
files["[Content_Types].xml"]=H+'<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types"><Default Extension="xml" ContentType="application/octet-stream" /><Default Extension="json" ContentType="application/octet-stream" /></Types>'
out=R/"solution/M365LicenceCommandCentre_1_0_1_0.zip"
with zipfile.ZipFile(out,"w",zipfile.ZIP_DEFLATED,compresslevel=9) as z:
    for k,v in files.items(): z.writestr(k,v)
print(out,out.stat().st_size)
