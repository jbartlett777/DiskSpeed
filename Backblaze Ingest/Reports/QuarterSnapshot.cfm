<!--- Get the first date of the current quarter loaded --->
<CFQUERY name="MaxDate" datasource="#DSN#">
	SELECT MAX(LastDate) AS LastDate
	FROM backblaze2.serial_numbers
	WHERE LastDate IS NOT NULL
</CFQUERY>
<CFSET FirstQuarterDate=CreateDate(
									Year(MaxDate.LastDate),
									(Quarter(MaxDate.LastDate) - 1) * 3 + 1,
									1
								  )>
<CFSET FirstQuarterDate=DateFormat(FirstQuarterDate,"yyyy-mm-dd")>

<CFOUTPUT>
<!---
<!--- Fetch queries to update the template HTML file --->
<CFQUERY name="BBFailed" datasource="#DSN#" cachedwithin="#CreateTimeSpan(1,0,0,0)#">
	SELECT COUNT(s.SerialID) as Cnt
	FROM backblaze2.serial_numbers s
	INNER JOIN backblaze2.models m ON m.ModelID=s.ModelID
	WHERE (s.LastDate >= '#FirstQuarterDate#' OR s.LastDate IS NULL)
	AND m.`Ignore`=0
	-- 1,030 target
	AND m.Model NOT IN (
		'CT250MX500SSD1', -- 2
		'HGST HMS5C4040ALE640', -- 1
		'HGST HMS5C4040BLE640', -- 1
		'HGST HUH721212ALE600', -- 16
		'HGST HUH728080ALE600', -- 1
		'Samsung SSD 850 EVO 1TB', -- 2
		'Seagate BarraCuda 120 SSD ZA250CM10003', -- 4
		'Seagate BarraCuda SSD ZA250CM10002', -- 1
		'ST10000NM001G', -- 1
		'ST10000NM0086', -- 12
		'ST12000NM0007', -- 11
		'ST12000NM000J', -- 2
		'ST14000NM000J', -- 2
		'ST14000NM001G', -- 21
		'ST14000NM0138', -- 15
		'ST16000NM000J', -- 1
		'ST500LM012 HN', -- 4
		'ST500LM030', -- 1
		'ST8000NM000A', -- 1
		'TOSHIBA MG07ACA14TEY', -- 5
		'TOSHIBA MG08ACA16TE', -- 22
		'TOSHIBA MG09ACA16TE', -- 1
		'TOSHIBA MG11ACA24TE', -- 3
		'TOSHIBA MQ01ABF050', -- 1
		'WDC WD5000LPVX', -- 4
		'WDC WUH721414ALE6L4', -- 8
		'WDC WUH722222ALE6L4', -- 42
		'WDC WUH722626ALE6L4', -- 4
		'WUH721816ALE6L4' -- 8
	)
AND s.Failed=1
</CFQUERY>
BBFailed: #BBFailed.Cnt#<br>
<CFSET FC=[
	{"Model":"CT250MX500SSD1","Count":2},
	{"Model":"HGST HMS5C4040ALE640","Count":1},
	{"Model":"HGST HMS5C4040BLE640","Count":1},
	{"Model":"HGST HUH721212ALE600","Count":16},
	{"Model":"HGST HUH728080ALE600","Count":1},
	{"Model":"Samsung SSD 850 EVO 1TB","Count":2},
	{"Model":"Seagate BarraCuda 120 SSD ZA250CM10003","Count":4},
	{"Model":"Seagate BarraCuda SSD ZA250CM10002","Count":1},
	{"Model":"ST10000NM001G","Count":1},
	{"Model":"ST10000NM0086","Count":12},
	{"Model":"ST12000NM0007","Count":11},
	{"Model":"ST12000NM000J","Count":2},
	{"Model":"ST14000NM000J","Count":2},
	{"Model":"ST14000NM001G","Count":21},
	{"Model":"ST14000NM0138","Count":15},
	{"Model":"ST16000NM000J","Count":1},
	{"Model":"ST500LM012 HN","Count":4},
	{"Model":"ST500LM030","Count":1},
	{"Model":"ST8000NM000A","Count":1},
	{"Model":"TOSHIBA MG07ACA14TEY","Count":5},
	{"Model":"TOSHIBA MG08ACA16TE","Count":22},
	{"Model":"TOSHIBA MG09ACA16TE","Count":1},
	{"Model":"TOSHIBA MG11ACA24TE","Count":3},
	{"Model":"TOSHIBA MQ01ABF050","Count":1},
	{"Model":"WDC WD5000LPVX","Count":4},
	{"Model":"WDC WUH721414ALE6L4","Count":8},
	{"Model":"WDC WUH722222ALE6L4","Count":42},
	{"Model":"WDC WUH722626ALE6L4","Count":4},
	{"Model":"WUH721816ALE6L4","Count":8}
]>


<!--- Get drive count --->
<CFQUERY name="BBDriveCountByModel" datasource="#DSN#" cachedwithin="#CreateTimeSpan(1,0,0,0)#">
	SELECT m.SchemaName, COUNT(s.SerialID) as Cnt
	FROM backblaze2.serial_numbers s
	INNER JOIN backblaze2.models m ON m.ModelID=s.ModelID
	WHERE (s.LastDate >= '2026-01-01' OR s.LastDate IS NULL)
	AND Model NOT IN (
		'HGST HUH721212ALN604', -- 9,780
		'ST10000NM001G', -- 28
		'ST8000DM005' -- 24
		)
	GROUP BY m.SchemaName
	ORDER BY m.SchemaName
</CFQUERY>

<CFSET DC=[
	{"Model":"HGST HUH721212ALN604","Count":9780},
	{"Model":"ST8000DM005","Count":24},
	{"Model":"ST10000NM001G","Count":28}
]>

<!--- Sum Cnt column of query --->
<CFSET BBDriveCount=0>
<CFLOOP index="CR" from="1" to="#BBDriveCountByModel.RecordCount#">
	<CFSET BBDriveCount=BBDriveCount + Val(BBDriveCountByModel.Cnt[CR])>
</CFLOOP>
BBDriveCount: #BBDriveCount#<br>

<!--- Get drive days --->
<CFSET BBDriveDays=0>
<CFQUERY name="Schemas" datasource="#DSN#">
	SHOW TABLES IN BACKBLAZE
</CFQUERY>
<hr>
<CFSET SeagateTotal=0>
<CFSET WDCTotal=0>
<CFSET HGSTSTotal=0>
<CFSET ToshibaTotal=0>
<CFLOOP index="CR" from="1" to="#Schemas.RecordCount#">
	<CFIF Left(Schemas.Tables_in_backblaze[CR],2) EQ "ST">
		<CFQUERY name="BBActiveModels" datasource="#DSN#" cachedwithin="#CreateTimeSpan(1,0,0,0)#">
			SELECT DISTINCT SerialID
			FROM backblaze.#Schemas.Tables_in_backblaze[CR]#
			WHERE Date >= '2026-01-01'
		</CFQUERY>
		<CFSET SeagateTotal=SeagateTotal + Val(BBActiveModels.RecordCount)>
	</CFIF>
	<CFIF Left(Schemas.Tables_in_backblaze[CR],2) EQ "WD">
		<CFQUERY name="BBActiveModels" datasource="#DSN#" cachedwithin="#CreateTimeSpan(1,0,0,0)#">
			SELECT DISTINCT SerialID
			FROM backblaze.#Schemas.Tables_in_backblaze[CR]#
			WHERE Date >= '2026-01-01'
		</CFQUERY>
		<CFSET WDCTotal=WDCTotal + Val(BBActiveModels.RecordCount)>
	</CFIF>
	<CFIF Left(Schemas.Tables_in_backblaze[CR],4) EQ "HGST">
		<CFQUERY name="BBActiveModels" datasource="#DSN#" cachedwithin="#CreateTimeSpan(1,0,0,0)#">
			SELECT DISTINCT SerialID
			FROM backblaze.#Schemas.Tables_in_backblaze[CR]#
			WHERE Date >= '2026-01-01'
		</CFQUERY>
		<CFSET HGSTSTotal=HGSTSTotal + Val(BBActiveModels.RecordCount)>
	</CFIF>
	<CFIF Left(Schemas.Tables_in_backblaze[CR],7) EQ "Toshiba">
		<CFQUERY name="BBActiveModels" datasource="#DSN#" cachedwithin="#CreateTimeSpan(1,0,0,0)#">
			SELECT DISTINCT SerialID
			FROM backblaze.#Schemas.Tables_in_backblaze[CR]#
			WHERE Date >= '2026-01-01'
		</CFQUERY>
		<CFSET ToshibaTotal=ToshibaTotal + Val(BBActiveModels.RecordCount)>
	</CFIF>
</CFLOOP>
<CFSET ModelTotal=SeagateTotal+WDCTotal+HGSTSTotal+ToshibaTotal>
SeagateTotal: #SeagateTotal#<br>
WDCTotal: #WDCTotal#<br>
HGSTSTotal: #HGSTSTotal#<br>
ToshibaTotal: #ToshibaTotal#<br>
ModelTotal: #ModelTotal#<br>
<hr>


<CFLOOP index="CR" from="1" to="#Schemas.RecordCount#">
	<!--- Exclude the additional models for drive days
	| Excluded model         |       Count |
	| ---------------------- | ----------: |
	| `hgst_huh728080ale600` |      86,921 |
	| `hgst_hus728t8tale6l4` |       1,629 |
	| `st14000nm000j`        |      37,258 |
	| `wdc_wd5000bpkt`       |         628 |
	| `wdc_wuh721816ale6l0`  |     267,868 |
	| **Total excluded**     | **394,304** |
	--->
	<CFIF ListFindNoCase("hgst_huh728080ale600,hgst_hus728t8tale6l4,st14000nm000j,wdc_wd5000bpkt,wdc_wuh721816ale6l0",Schemas.Tables_in_backblaze[CR]) EQ 0>
		<CFQUERY name="BBModelDays" datasource="#DSN#" cachedwithin="#CreateTimeSpan(1,0,0,0)#">
			SELECT COUNT(1) AS Cnt
			FROM backblaze.#Schemas.Tables_in_backblaze[CR]#
			WHERE Date >= '2026-01-01'
		</CFQUERY>
		<CFSET BBDriveDays=BBDriveDays + Val(BBModelDays.Cnt)>
	</CFIF>
</CFLOOP>
BBDriveDays: #BBDriveDays# - expect 30203180<br>
<CFSET DayCnt=[
	{"Model":"HGST HUH728080ALE600","Count":86921},
	{"Model":"HGST HUS728T8TALE6L4","Count":1629},
	{"Model":"ST14000NM000J","Count":37258},
	{"Model":"WDC WD5000BPKT","Count":628},
	{"Model":"WDC WUH721816ALE6L0","Count":267868}
]>
--->
<!--- Fetch full drive data --->



<CFQUERY name="Failed" datasource="#DSN#">
	SELECT COUNT(s.SerialID) as Cnt
	FROM backblaze2.serial_numbers s
	INNER JOIN backblaze2.models m ON m.ModelID=s.ModelID
	WHERE (s.LastDate >= '#FirstQuarterDate#' OR s.LastDate IS NULL)
	AND m.`Ignore`=0
	AND s.Failed=1
</CFQUERY>
Failed: #Failed.Cnt#<br>

<!--- Get drive count --->
<CFQUERY name="DriveCountByModel" datasource="#DSN#">
	SELECT m.SchemaName, COUNT(s.SerialID) as Cnt
	FROM backblaze2.serial_numbers s
	INNER JOIN backblaze2.models m ON m.ModelID=s.ModelID
	WHERE (s.LastDate >= '#FirstQuarterDate#' OR s.LastDate IS NULL)
	GROUP BY m.SchemaName
	ORDER BY m.SchemaName
</CFQUERY>

<!--- Sum Cnt column of query --->
<CFSET DriveCount=0>
<CFLOOP index="CR" from="1" to="#DriveCountByModel.RecordCount#">
	<CFSET DriveCount=DriveCount + Val(DriveCountByModel.Cnt[CR])>
</CFLOOP>
DriveCount: #DriveCount#<br>

<!--- Get drive days --->
<CFSET DriveDays=0>
<CFQUERY name="Schemas" datasource="#DSN#">
	SHOW TABLES IN BACKBLAZE
</CFQUERY>
<CFLOOP index="CR" from="1" to="#Schemas.RecordCount#">
	<CFQUERY name="ModelDays" datasource="#DSN#" cachedwithin="#CreateTimeSpan(1,0,0,0)#">
		SELECT COUNT(1) AS Cnt
		FROM backblaze.#Schemas.Tables_in_backblaze[CR]#
		WHERE Date >= '#FirstQuarterDate#'
	</CFQUERY>
	<CFSET DriveDays=DriveDays + Val(ModelDays.Cnt)>
</CFLOOP>
DriveDays: #DriveDays#<br>
</CFOUTPUT>


<!---
<CFSET HTML=Replace(HTML,"1,234",NumberFormat(BBDriveCount,"9,999"))>
<CFSET HTML=Replace(HTML,"4,567",NumberFormat(BBFailed.cnt,"9,999"))>
<CFSET HTML=Replace(HTML,"8,901",NumberFormat(BBDriveDays,"9,999"))>
--->
<CFSET HTML=Replace(HTML,"2,345",NumberFormat(DriveCount,"9,999"))>
<CFSET HTML=Replace(HTML,"6,789",NumberFormat(Failed.cnt,"9,999"))>
<CFSET HTML=Replace(HTML,"0,123",NumberFormat(DriveDays,"9,999"))>
<!---
<CFSET HTML=ReplaceNoCase(HTML,"<pie","<canvas","All")>
<CFSET HTML=ReplaceNoCase(HTML,"</pie>","</canvas>","All")>
--->
<CFSET HTML=Replace(HTML,'[PieChart]','<canvas id="PopPie" />')>

<!---
<!--- Exclusion dialog --->
<CFSET ModelA=REMatchNoCase('<tr id="ModelA">[\w\d\s\W\D\S]+?HGST HUH721212ALN604[\w\d\s\W\D\S]+?<\/tr>',HTML)>
<CFSET ModelB=REMatchNoCase('<tr id="ModelB">[\w\d\s\W\D\S]+?Seagate BarraCuda 120 SSD ZA250CM10003[\w\d\s\W\D\S]+?<\/tr>',HTML)>
<CFSET ModelC=REMatchNoCase('<tr id="ModelC">[\w\d\s\W\D\S]+?HGST HUH728080ALE600[\w\d\s\W\D\S]+?<\/tr>',HTML)>
<CFIF ArrayLen(ModelA) NEQ 1 OR ArrayLen(ModelB) NEQ 1 OR ArrayLen(ModelC) NEQ 1>
	<CFOUTPUT>Exclusion regex not matching correctly</CFOUTPUT>
	<cfdump var=#ModelA# label="ModelA">
	<cfdump var=#ModelB# label="ModelB">
	<cfdump var=#ModelC# label="ModelC">
	<CFABORT>
</CFIF>
<CFSET Rows="">
<CFSET Row=Replace(ModelA[1]," id=""ModelA""","")>
<CFSET Row=Replace(Row,"<td ","<td valign=""top""")>
<CFLOOP index="i" from="1" to="#ArrayLen(DC)#">
	<CFSET Rows=Rows & Replace(Replace(Row,"HGST HUH721212ALN604",DC[i].Model),"9,780",NumberFormat(DC[i].Count,"9,999")) & Chr(10)>
</CFLOOP>
<CFSET HTML=Replace(HTML,ModelA[1],Rows)>

<CFSET Rows="">
<CFSET Row=Replace(ModelB[1]," id=""ModelB""","")>
<CFSET Row=Replace(Row,"<td ","<td valign=""top""")>
<CFLOOP index="i" from="1" to="#ArrayLen(FC)#">
	<CFSET Rows=Rows & Replace(Replace(Row,"Seagate BarraCuda 120 SSD ZA250CM10003",FC[i].Model),"2,222",NumberFormat(FC[i].Count,"9,999")) & Chr(10)>
</CFLOOP>
<CFSET HTML=Replace(HTML,ModelB[1],Rows)>

<CFSET Rows="">
<CFSET Row=Replace(ModelC[1]," id=""ModelC""","")>
<CFSET Row=Replace(Row,"<td ","<td valign=""top""")>
<CFLOOP index="i" from="1" to="#ArrayLen(DayCnt)#">
	<CFSET Rows=Rows & Replace(Replace(Row,"HGST HUH728080ALE600",DayCnt[i].Model),"3,333",NumberFormat(DayCnt[i].Count,"9,999")) & Chr(10)>
</CFLOOP>
<CFSET HTML=Replace(HTML,ModelC[1],Rows)>

<CFSET HTML=Replace(HTML,'<div id="BBModelInfo"','<div style="display:none" id="BBModelInfo"')>
--->

<CFQUERY name="HGST" dbtype="Query">
	SELECT SUM(TotalDrives) AS TotalDrives
	FROM BrandReport
	WHERE Brand='HGST'
</CFQUERY>
<CFQUERY name="Seagate" dbtype="Query">
	SELECT SUM(TotalDrives) AS TotalDrives
	FROM BrandReport
	WHERE Brand='Seagate'
</CFQUERY>
<CFQUERY name="Toshiba" dbtype="Query">
	SELECT SUM(TotalDrives) AS TotalDrives
	FROM BrandReport
	WHERE Brand='Toshiba'
</CFQUERY>
<CFQUERY name="WDC" dbtype="Query">
	SELECT SUM(TotalDrives) AS TotalDrives
	FROM BrandReport
	WHERE Brand='WDC'
</CFQUERY>
<CFQUERY name="Other" dbtype="Query">
	SELECT SUM(TotalDrives) AS TotalDrives
	FROM BrandReport
	WHERE Brand NOT IN ('HGST','Seagate','Toshiba','WDC')
</CFQUERY>

<CFSET Total=HGST.TotalDrives + Seagate.TotalDrives + Toshiba.TotalDrives + WDC.TotalDrives + Other.TotalDrives>
<CFSET HGSTAvg=Val(NumberFormat(HGST.TotalDrives / Total / 0.01,"99.99"))>
<CFSET SeagateAvg=Val(NumberFormat(Seagate.TotalDrives / Total / 0.01,"99.99"))>
<CFSET ToshibaAvg=Val(NumberFormat(Toshiba.TotalDrives / Total / 0.01,"99.99"))>
<CFSET WDCAvg=Val(NumberFormat(WDC.TotalDrives / Total / 0.01,"99.99"))>
<CFSET OtherAvg=Val(NumberFormat(Other.TotalDrives / Total / 0.01,"99.99"))>

<!--- Add chart.js --->
<CFSET HTML=ReplaceNoCase(HTML,"</head>","<script src=""https://cdn.jsdelivr.net/npm/chart.js""></script>#Chr(10)#</head>")>

<!--- Load in BBPie.html and extract the javascript section and add it to HTML
<CFFILE action="read" file="C:\CFM\Backblaze\Reports\BBPie.html" variable="BBPieHTML">
<CFSET JS=REMatch('<script>[\w\d\s\W\D\S]+?</script>',BBPieHTML)>
<CFSET HTML=ReplaceNoCase(HTML,"</body>",JS[1] & "</body>")>
 --->
<CFFILE action="read" file="C:\CFM\Backblaze\Reports\BBPie2.html" variable="BBPieHTML">
<CFSET JS=REMatch('<script>[\w\d\s\W\D\S]+?</script>',BBPieHTML)>
<CFSET JS[1]=Replace(JS[1],"[7.75, 33.02, 33.93, 25.3]","[#HGSTAvg#, #SeagateAvg#, #ToshibaAvg#, #WDCAvg#, #OtherAvg#]")>
<CFSET HTML=ReplaceNoCase(HTML,"</body>",JS[1] & "</body>")>

<!--- Disclaimer popup
<CFSAVECONTENT variable="JS">
<CFOUTPUT>
<script>
function ShowDisclaimer() {
	document.getElementById('BBModelInfo').style.display='block';
}
function HideDisclaimer() {
	document.getElementById('BBModelInfo').style.display='none';
}
</script>
</CFOUTPUT>
</CFSAVECONTENT>
<CFSET HTML=Replace(HTML,'[here]','<a href="javascript:void(0)" onClick="ShowDisclaimer()">[here]</a>')>
<CFSET HTML=Replace(HTML,'id="BBDisclaimerCloseButton"','id="BBDisclaimerCloseButton" onClick="HideDisclaimer()"')>
<CFSET HTML=Replace(HTML,"</head>",JS & "</head>")>
 --->
