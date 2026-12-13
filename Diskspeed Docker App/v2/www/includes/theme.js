// Light / Dark / Auto colour theme.
// The choice from the header switch is kept in localStorage ("DiskSpeedTheme"). Auto, the default,
// follows the browser/OS setting (prefers-color-scheme). This script sets data-theme="light" or "dark"
// on <html>; includes/theme.css only styles data-theme="dark", so the light pages stay as they were.
// Load it in <head> after Highcharts, so charts drawn later already get the dark colours.
var DiskSpeedTheme = (function () {
	var StorageKey = 'DiskSpeedTheme';
	var DarkMedia = window.matchMedia ? window.matchMedia('(prefers-color-scheme: dark)') : null;
	var ChartTheme = 'light';
	var LightChart = null;
	// The choice made on this page when localStorage could not keep it (blocked, or full)
	var Chosen = null;

	// Chart colours of the Hard Drive Database dark pages (hddb/Drives/DispModelInfoGraph.cfm), with
	// axis labels, data labels, box fill and menu button from the Highcharts dark-unica theme.
	var DarkChart = {
		colors: ['#2b908f', '#90ee7e', '#f45b5b', '#7798bf', '#aaeeee', '#ff0066', '#eeaaee', '#55bf3b', '#df5353', '#7798bf', '#aaeeee'],
		chart: {backgroundColor: 'rgba(255, 255, 255, 0.0)', plotBorderColor: '#606063'},
		title: {style: {color: '#e0e0e3'}},
		subtitle: {style: {color: '#e0e0e3'}},
		xAxis: {gridLineColor: '#707073', lineColor: '#b0b0b0', minorGridLineColor: '#505053', tickColor: '#909090', labels: {style: {color: '#e0e0e3'}}, title: {style: {color: '#a0a0a3'}}},
		yAxis: {gridLineColor: '#707073', lineColor: '#b0b0b0', minorGridLineColor: '#505053', tickColor: '#909090', labels: {style: {color: '#e0e0e3'}}, title: {style: {color: '#a0a0a3'}}},
		legend: {itemStyle: {color: '#e0e0e3'}, itemHoverStyle: {color: '#ffffff'}, itemHiddenStyle: {color: '#606063'}},
		plotOptions: {series: {dataLabels: {color: '#e0e0e3'}}, boxplot: {fillColor: '#505053'}},
		navigation: {buttonOptions: {symbolStroke: '#dddddd', theme: {fill: '#505053'}}}
	};
	// Highcharts keeps its axis defaults outside getOptions(): these are the light values of Highcharts 10.3.3.
	var LightAxis = {gridLineColor: '#e6e6e6', lineColor: '#ccd6eb', minorGridLineColor: '#f2f2f2', tickColor: '#ccd6eb', labels: {style: {color: '#666666'}}, title: {style: {color: '#666666'}}};

	function Choice() {
		var Value = Chosen;
		if (Value === null) {
			try {
				Value = window.localStorage.getItem(StorageKey);
			} catch (e) {}
		}
		return (Value === 'light' || Value === 'dark') ? Value : 'auto';
	}

	function Resolved() {
		var Value = Choice();
		if (Value !== 'auto') return Value;
		return (DarkMedia && DarkMedia.matches) ? 'dark' : 'light';
	}

	// Copy the options named in Template from Source: the Highcharts light defaults, for switching back.
	function Pick(Source, Template) {
		var Out = {};
		for (var Name in Template) {
			var Value = Source ? Source[Name] : undefined;
			if (Template[Name] instanceof Array) {
				Out[Name] = Value ? Value.slice() : null;
			} else if (typeof Template[Name] === 'object') {
				Out[Name] = Pick(Value, Template[Name]);
			} else {
				Out[Name] = (Value === undefined) ? null : Value;
			}
		}
		return Out;
	}

	function ApplyChartTheme(Theme) {
		var H = window.Highcharts;
		if (!H || Theme === ChartTheme) return;
		if (!LightChart) {
			LightChart = Pick(H.getOptions(), DarkChart);
			LightChart.xAxis = LightAxis;
			LightChart.yAxis = LightAxis;
		}
		var From = (Theme === 'dark') ? LightChart : DarkChart;
		var To = (Theme === 'dark') ? DarkChart : LightChart;
		ChartTheme = Theme;
		H.setOptions(To);
		// Charts already on the page: recolour in place, so a running benchmark keeps going.
		for (var i = 0; i < H.charts.length; i++) {
			var Chart = H.charts[i];
			if (!Chart) continue;
			// Series coloured from the palette keep their place in it; series with another colour keep that.
			// The place is noted before Chart.update() below recolours some series, and kept per chart,
			// because the dark palette repeats two colours.
			if (!Chart.ThemeColorIndex) Chart.ThemeColorIndex = [];
			for (var s = 0; s < Chart.series.length; s++) {
				var Series = Chart.series[s];
				if (Chart.ThemeColorIndex[s] === undefined) {
					// Benchmark.cfm gives its series Highcharts.getOptions().colors[n] as their own colour, with
					// colorIndex n: Highcharts only sets Series.colorIndex for series without a colour of their own
					var Index = (typeof Series.options.colorIndex === 'number') ? Series.options.colorIndex : Series.colorIndex;
					if (typeof Index !== 'number' || From.colors[Index % From.colors.length] !== Series.color) Index = From.colors.indexOf(Series.color);
					Chart.ThemeColorIndex[s] = Index;
				}
			}
			// colors too: series added later (a running benchmark) take their colour from the chart's own list
			Chart.update({colors: To.colors, chart: To.chart, title: To.title, subtitle: To.subtitle, legend: To.legend, plotOptions: To.plotOptions, navigation: To.navigation}, false);
			for (var a = 0; a < Chart.axes.length; a++) {
				var Axis = Chart.axes[a];
				if (Axis.coll === 'xAxis' || Axis.coll === 'yAxis') Axis.update(To[Axis.coll], false);
			}
			for (s = 0; s < Chart.series.length; s++) {
				if (Chart.ThemeColorIndex[s] >= 0) Chart.series[s].update({color: To.colors[Chart.ThemeColorIndex[s] % To.colors.length]}, false);
			}
			Chart.redraw(false);
		}
	}

	function ShowChoice() {
		var Select = document.getElementById('ThemeSelect');
		if (Select) Select.value = Choice();
	}

	function Apply() {
		var Theme = Resolved();
		document.documentElement.setAttribute('data-theme', Theme);
		ApplyChartTheme(Theme);
		ShowChoice();
	}

	function Set(Value) {
		try {
			window.localStorage.setItem(StorageKey, Value);
			Chosen = null;
		} catch (e) {
			Chosen = Value;
		}
		Apply();
	}

	Apply();
	document.addEventListener('DOMContentLoaded', ShowChoice);
	// Other DiskSpeed pages and frames follow a change made in one of them.
	window.addEventListener('storage', function (e) {
		if (e.key === StorageKey) Apply();
	});
	if (DarkMedia) {
		if (DarkMedia.addEventListener) {
			DarkMedia.addEventListener('change', Apply);
		} else if (DarkMedia.addListener) {
			DarkMedia.addListener(Apply);
		}
	}
	return {Set: Set};
})();
