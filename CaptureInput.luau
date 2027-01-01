--!strict
-- Capture button edges are recorded in predicted root attributes, then handled server-side after simulation.
local group = {}
group.Actions = {
	{Name = "CaptureAction", Type = Enum.InputActionType.Bool, Keys = {Enum.KeyCode.C, Enum.KeyCode.ButtonR1}, Scriptable = true},
}

function group.SimulatePlayer(_player: Player, _humanoid: Humanoid, root: BasePart, context: Instance, _deltaTime: number)
	local action = context:FindFirstChild("CaptureAction")
	local held = action ~= nil and action:IsA("InputAction") and action:GetState() == true
	local wasHeld = root:GetAttribute("CaptureWasHeld") == true
	root:SetAttribute("CaptureWasHeld", held)
	if held and not wasHeld then
		root:SetAttribute("CaptureInputSerial", (root:GetAttribute("CaptureInputSerial") or 0) + 1)
	end
end

return group