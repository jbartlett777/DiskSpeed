<CFSET SQL="
SELECT '[brand]' as Brand, m.Model, m.Capacity, m.TotalDrives, SUM(s.Failed) as TotalFailed, SUM(s.Failed) / m.TotalDrives / 0.01 as FailRate,
       COUNT(s2.SerialID) AS ActiveDrives,
       Min(s.FirstDate) as FirstDate, Max(s.LastDate) as LastDate, m.DriveDays,
       Avg(TIMESTAMPDIFF(month,s3.FirstDate,COALESCE(s3.LastDate, '#LastQuarterDate#'))) as AverageAgeMonth,
	   Avg(s3.ActiveDays) as AverageDriveRunDays
FROM backblaze2.serial_numbers s
INNER JOIN backblaze2.models m ON s.ModelID=m.ModelID
INNER JOIN backblaze2.serial_numbers s3 ON s3.SerialID=s.SerialID
LEFT JOIN backblaze2.serial_numbers s2 ON s2.SerialID=s.SerialID AND s2.LastDate IS NULL
WHERE s.ModelID IN (SELECT ModelID FROM backblaze2.models WHERE Model LIKE '[model]%' AND `Ignore`=0)
GROUP BY m.Model, m.Capacity, m.TotalDrives, m.DriveDays
">

<CFSET BrandStrings=[
	{"Brand":"Crucial","Match":"CT"},
	{"Brand":"HGST","Match":"HGST"},
	{"Brand":"Hitachi","Match":"Hitachi"},
	{"Brand":"HP","Match":"HP"},
	{"Brand":"Intel","Match":"SSDSC"},
	{"Brand":"Micron","Match":"Micron"},
	{"Brand":"Micron","Match":"MTF"},
	{"Brand":"Samsung","Match":"Samsung"},
	{"Brand":"Seagate","Match":"Seagate"},
	{"Brand":"Seagate","Match":"ST"},
	{"Brand":"Toshiba","Match":"TOSHIBA"},
	{"Brand":"WDC","Match":"WD"},
	{"Brand":"WDC","Match":"WUH"}
]>

<CFLOOP index="i" from="1" to="#ArrayLen(BrandStrings)#">
	<CFSET RunSQL=Replace(SQL,"[brand]",BrandStrings[i].Brand)>
	<CFSET RunSQL=Replace(RunSQL,"[model]",BrandStrings[i].Match)>
	<CFQUERY name="Report" datasource="#DSN#">#PreserveSingleQuotes(RunSQL)#</CFQUERY>

	<CFIF i EQ 1>
		<CFSET BrandReport=Report>
	<CFELSE>
		<CFQUERY name="tmp" dbtype="Query">
			SELECT Brand, Model, Capacity, TotalDrives, TotalFailed, FailRate, ActiveDrives, FirstDate, LastDate, DriveDays, AverageAgeMonth, AverageDriveRunDays
			FROM BrandReport
			UNION
			SELECT Brand, Model, Capacity, TotalDrives, TotalFailed, FailRate, ActiveDrives, FirstDate, LastDate, DriveDays, AverageAgeMonth, AverageDriveRunDays
			FROM Report
			ORDER BY Brand, Capacity DESC
		</CFQUERY>
		<CFSET BrandReport=Tmp>
	</CFIF>
</CFLOOP>

<!--- Set last date to null if active drives > 0 --->
<CFLOOP index="i" from="1" to="#BrandReport.RecordCount#">
	<CFIF BrandReport.ActiveDrives[i] GT 0>
		<CFSET QuerySetCell(BrandReport,"LastDate","",i)>
	</CFIF>
</CFLOOP>
<!---
<CFSET BrandArray=ArrayNew(1)>
<CFLOOP index="CR" from="1" to="#BrandReport.RecordCount#">
	<CFSET Row=StructNew("ordered")>
	<CFSET Row.id=CR>
	<CFSET Row.Brand=BrandReport.Brand[CR]>
	<CFSET Row.Model=BrandReport.Model[CR]>
	<CFSET Row.Capacity=BrandReport.Capacity[CR]>
	<CFSET Row.TotalDrives=BrandReport.TotalDrives[CR]>
	<CFSET Row.TotalFailed=BrandReport.TotalFailed[CR]>
	<CFSET Row.FailRate=BrandReport.FailRate[CR]>
	<CFSET Row.ActiveDrives=BrandReport.ActiveDrives[CR]>
	<CFSET Row.FirstDate=DateFormat(BrandReport.FirstDate[CR],"yyyy-mm-dd")>>
	<CFIF BrandReport.LastDate[CR] EQ "">
		<CFSET Row.LastDate="">
	<CFELSE>
		<CFSET Row.LastDate=DateFormat(BrandReport.LastDate[CR],"yyyy-mm-dd")>
	</CFIF>
	<CFSET Row.DriveDays=BrandReport.DriveDays[CR]>
	<CFSET Row.AverageAgeMonth=BrandReport.AverageAgeMonth[CR]>
	<CFSET BrandArray[CR]=Row>
</CFLOOP>
--->
<!--- Extract the brand section --->
<CFSET BrandRegEx='<div class="\S+?">\s+?<span class="\S+?">BrandItem[\w\d\s\W\D|S]+?</div>'>
<CFSET BrandSection=REMatchNoCase(BrandRegEx,HTML)>
<CFIF ArrayLen(BrandSection) NEQ 1>
	<CFOUTPUT>Unable to determine the brand section</CFOUTPUT><CFDUMP var=#BrandSection#><cfexit method="exittemplate">
</CFIF>
<!--- Build brand section --->
<CFSET Line=Replace(BrandSection[1],"BrandItem","&nbsp;All&nbsp;")>
<CFSET Line=Replace(Line,"<div ","<div onClick=""FilterBrand('')"" id=""Brand_All"" ")>
<CFSET BrandBlock=Line>
<!--- Get distinct brands --->
<CFQUERY name="Brands" dbtype="Query">
	SELECT DISTINCT Brand
	FROM BrandReport
	ORDER BY Brand
</CFQUERY>
<CFLOOP index="CR" from="1" to="#Brands.RecordCount#">
	<CFSET Line=Replace(BrandSection[1],"BrandItem","&nbsp;#Brands.Brand[CR]#&nbsp;")>
	<CFSET Line=Replace(Line,"<div ","<div onClick=""FilterBrand('#Brands.Brand[CR]#')"" id=""Brand_#Brands.Brand[CR]#"" ")>
	<CFSET BrandBlock=BrandBlock & Line & Chr(10)>
</CFLOOP>
<!--- Drop in brands --->
<CFSET HTML=Replace(HTML,BrandSection[1],BrandBlock)>

<!--- Process rows --->
<CFSET RowRegEx='\s+?<tr id="row_"[\w\d\s\W\D\S]+?</tr>'>
<CFSET RowSection=ReMatchNoCase(RowRegEx,HTML)>

<!--- Loop over row data --->
<CFSET RowBlocks="">
<CFSET BrandRef=StructNew()>
<CFLOOP index="CR" from="1" to="#Brands.RecordCount#">
	<CFSET BrandRef[Brands.Brand[CR]]="x">
</CFLOOP>
<CFLOOP index="CR" from="1" to="#BrandReport.RecordCount#">
	<CFSET RowBlock=RowSection[1]>
	<CFSET BrandRef[BrandReport.Brand[CR]]=ListAppend(BrandRef[BrandReport.Brand[CR]],CR)>
	<CFSET RowBlock=Replace(RowBlock,"<tr id=""row_"">","<tr id=""BrandRow_#CR#"">")>
	<CFSET RowBlock=Replace(RowBlock,"TableBrand",BrandReport.Brand[CR])>
	<CFSET RowBlock=Replace(RowBlock,"CT250MX500SSD1",BrandReport.Model[CR])>
	<CFSET RowBlock=Replace(RowBlock,'data-order="010"','data-order="#BrandReport.Capacity[CR]#"')>
	<CFSET RowBlock=Replace(RowBlock,"250 GB",KBytes(BrandReport.Capacity[CR]))>
	<CFSET RowBlock=Replace(RowBlock,"8,765",NumberFormat(BrandReport.TotalDrives[CR],"9,999"))>
	<CFSET RowBlock=Replace(RowBlock,"9,876",NumberFormat(BrandReport.TotalFailed[CR],"9,999"))>
	<CFSET RowBlock=Replace(RowBlock,"1.8",NumberFormat(BrandReport.FailRate[CR],"9.9"))>
	<CFSET RowBlock=Replace(RowBlock,"4,321",NumberFormat(BrandReport.ActiveDrives[CR],"9,999"))>
	<CFSET RowBlock=Replace(RowBlock,"9,998",NumberFormat(BrandReport.AverageDriveRunDays[CR],"9,999"))>
	<CFIF BrandReport.LastDate[CR] EQ "">
		<CFSET RowBlock=Replace(RowBlock,"Nov 2021 - Current",DateFormat(BrandReport.FirstDate[CR],"mmm yyyy") & " - Current")>
	<CFELSE>
		<CFSET RowBlock=Replace(RowBlock,"Nov 2021 - Current",DateFormat(BrandReport.FirstDate[CR],"mmm yyyy") & " - " & DateFormat(BrandReport.LastDate[CR],"mmm yyyy"))>
	</CFIF>
	<CFSET RowBlock=Replace(RowBlock,"884,472",NumberFormat(BrandReport.DriveDays[CR],"9,999"))>
	<CFSET RowBlock=Replace(RowBlock,"1,135",NumberFormat(BrandReport.AverageAgeMonth[CR],"9,999"))>
	<!--- Append the row to the output --->
	<CFSET RowBlocks=RowBlocks & RowBlock>
</CFLOOP>
<CFLOOP index="CR" from="1" to="#Brands.RecordCount#">
	<CFSET BrandRef[Brands.Brand[CR]]=BrandRef[Brands.Brand[CR]] & ",">
</CFLOOP>
<!--- Drop in row --->
<CFSET HTML=Replace(HTML,RowSection[1],RowBlocks)>

<CFSAVECONTENT variable="JS">
<CFOUTPUT>
<link href="https://cdn.datatables.net/v/dt/dt-3.1.2/fh-5.1.1/datatables.min.css" rel="stylesheet" integrity="sha384-0rh5Fnx+ub850VMyeIFuPDekXmFZOMZKySc1YgOCfjynXAbLrJVs6KtHg75vi87o" crossorigin="anonymous">
<script src="https://cdn.datatables.net/v/dt/dt-3.1.2/fh-5.1.1/datatables.min.js" integrity="sha384-Nc+gHoIGrDINbWIMQfjM8TvzZR+Vj/lGIjEtOqPhMIw8+pWT9K0w+WvDi1IOEjV+" crossorigin="anonymous"></script>
<script src="https://code.jquery.com/jquery-4.0.0.slim.min.js" integrity="sha256-8DGpv13HIm+5iDNWw1XqxgFB4mj+yOKFNb+tHBZOowc=" crossorigin="anonymous"></script>
</CFOUTPUT>
</CFSAVECONTENT>

<CFSET HTML=Replace(HTML,"</head>","#JS#</head>")>


<CFSAVECONTENT variable="JS">
<CFOUTPUT>
<style type="text/css">
.BackgroundHighlight {background-color: rgba(251, 236, 54, 0.44);}
.HiddenText {color: rgba(0,0,0,0);}
.dt-info {
	color: white !important;
}
.dt-search {
	color: white !important;
}
div.dt-container div.dt-layout-row {
	margin: 0 !important;
}
</style>
<script>
var SelectedTab='FailureRates';
function ShowTab(Tab) {
	document.getElementById(SelectedTab + 'Body').style.display='none';
	document.getElementById(SelectedTab + 'Tab').classList.remove('BackgroundHighlight');

	SelectedTab=Tab;
	document.getElementById(SelectedTab + 'Body').style.display='flex';
	document.getElementById(SelectedTab + 'Tab').classList.add('BackgroundHighlight');
}
//document.getElementById('FailureRatesBody').style.display='none';
ShowTab('QuarterlyStatistics');

// Initialise a DataTable
const table = new DataTable('##BrandStatsTable', {
    // Options
	paging: false,       // Disable pagination
	scrollY: '500px',    // Maximum scrollable height
	scrollCollapse: true, // Shrink if fewer rows exist
	searching: true,     // Allow filtering
	ordering: true,      // Allow column sorting
	info: true,           // Display record counts
	layout: {
		topStart: false,
		topEnd: false,
		bottomStart: 'info',
		bottomEnd: 'search'
	},
	language: {
		info: '_TOTAL_ entries',
		infoEmpty: '0 entries',
		infoFiltered: ''
	},
	columnDefs: [
		{
			targets: 0,
			visible: false
		},
		{
			targets: 2,
			type: 'num'
		}
	]
});

var CurrBrandSelected='Brand_All';
function FilterBrand(Brand) {
    table.column(0).search(Brand, { exact: false }).draw();
	if (Brand == '') Brand='All';
	document.getElementById(CurrBrandSelected).classList.remove('BackgroundHighlight');
	CurrBrandSelected='Brand_' + Brand;
	document.getElementById(CurrBrandSelected).classList.add('BackgroundHighlight');
}
document.getElementById('Brand_All').classList.add('BackgroundHighlight');

</script>
</CFOUTPUT>
</CFSAVECONTENT>


<CFSET HTML=Replace(HTML,'<table id="BrandStatsTable" class="','<table id="BrandStatsTable" class="compact nowrap ')>

<!--- Quarterly / Failure rate tab group --->
<CFSET HTML=Replace(HTML,'id="QuarterlyStatisticsTab"','id="QuarterlyStatisticsTab" onClick="ShowTab(''QuarterlyStatistics'')"')>
<CFSET HTML=Replace(HTML,'id="FailureRatesTab"','id="FailureRatesTab" onClick="ShowTab(''FailureRates'')"')>

<CFSET HTML=Replace(HTML,"</body>","#JS#</body>")>

