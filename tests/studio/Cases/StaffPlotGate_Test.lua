--!strict
-- CM2-HOTFIX4: the staff plot gate opens a plot only for the session syncPlotWorld marked.
return function(t)
	local Services = game:GetService("ServerScriptService"):WaitForChild("Server"):WaitForChild("Services")
	local StaffPlotGate = require(Services:WaitForChild("StaffPlotGate"))
	local expect = t.expect

	local A = "save:a"
	local B = "save:b"
	local PLOT_1 = "Plot_01"
	local PLOT_2 = "Plot_02"

	t.test("closed until marked", function()
		local gate = StaffPlotGate.new()
		expect.equal(gate:plotFor(A, PLOT_1, 7), nil)
	end)

	t.test("open for the marked session only", function()
		local gate = StaffPlotGate.new()
		gate:mark(A, PLOT_1, 7)
		expect.equal(gate:plotFor(A, PLOT_1, 7), PLOT_1)
		expect.equal(gate:plotFor(A, PLOT_1, 8), nil)
		expect.equal(gate:plotFor(A, PLOT_2, 7), nil)
		expect.equal(gate:plotFor(A, nil, 7), nil)
		expect.equal(gate:plotFor(A, PLOT_1, nil), nil)
		expect.equal(gate:plotFor(B, PLOT_1, 7), nil)
	end)

	t.test("clearPlot closes that plot only", function()
		local gate = StaffPlotGate.new()
		gate:mark(A, PLOT_1, 7)
		gate:mark(B, PLOT_2, 9)
		gate:clearPlot(PLOT_1)
		expect.equal(gate:plotFor(A, PLOT_1, 7), nil)
		expect.equal(gate:plotFor(B, PLOT_2, 9), PLOT_2)
	end)

	t.test("mark with nil token removes", function()
		local gate = StaffPlotGate.new()
		gate:mark(A, PLOT_1, 7)
		gate:mark(A, PLOT_1, nil)
		expect.equal(gate:plotFor(A, PLOT_1, 7), nil)
	end)
end
