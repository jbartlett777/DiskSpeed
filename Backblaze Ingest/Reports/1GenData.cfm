<!--- Load in the Backblaze template --->

<CFFILE action="read" file="D:\Website Exports\shrewd-peach-camphor\strangejourney.net\www\hddb\Templates\back-blaze-data.html" variable="HTML">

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
<CFSET LastQuarterDate=DateAdd("d",-1,DateAdd("q",1,FirstQuarterDate))>
<CFSET FirstQuarterDate=DateFormat(FirstQuarterDate,"yyyy-mm-dd")>
<CFSET LastQuarterDate=DateFormat(LastQuarterDate,"yyyy-mm-dd")>

<!--- Update the brand stats --->
<CFINCLUDE template="BrandStats.cfm">

<!--- Update the quarter snapshot data --->
<CFINCLUDE template="QuarterSnapshot.cfm">


<!--- Update link path references --->
<CFSET HTML=ReplaceNoCase(HTML,"href=""./","href=""/hddb/Templates/","All")>
<CFSET HTML=Replace(HTML,"2026 Q1",Year(FirstQuarterDate) & " Q" & Quarter(FirstQuarterDate),"All")>

<!--- Save the updated template --->
<CFFILE action="write"
		file="D:\Website Exports\shrewd-peach-camphor\strangejourney.net\www\hddb\Templates\back-blaze-data-rendered.html"
		output="#HTML#"
		addnewline="no"
		mode="666">

<CFOUTPUT>#HTML#</CFOUTPUT>