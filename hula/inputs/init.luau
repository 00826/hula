--!strict

local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local GamepadService = game:GetService("GamepadService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

export type keybind = {
	key: string;
	value: { number };
	preferredinputbinds: { [Enum.PreferredInput]: { number } };
}

--- ### inputs.luau
---
--- input service wrapper
local inputs = {
	--- interally-resolved preferred input based on recency
	preferredinput = Enum.PreferredInput.KeyboardAndMouse;
	preferredinputflag = "h_preferredinput";

	--- used by `inputs.readkeybindsboundtoinputobject()` \
	--- to convert mouse clicks (`Enum.UserInputType`) to their `Enum.KeyCode` equivalent
	inputtypestokeycodes = {
		[Enum.UserInputType.MouseButton1] = Enum.KeyCode.MouseLeftButton;
		[Enum.UserInputType.MouseButton2] = Enum.KeyCode.MouseRightButton;
		[Enum.UserInputType.MouseButton3] = Enum.KeyCode.MouseMiddleButton;
		[Enum.UserInputType.MouseWheel] = Enum.KeyCode.MouseWheel;
	};

	--- `Enum.UserInputType -> Enum.PreferredInput` conversion table \
	--- `Enum.UserInputType.TextInput` is omitted and should be accounted for externally
	inputtypestopreferredinputs = {
		[Enum.UserInputType.None] = Enum.PreferredInput.KeyboardAndMouse;
		[Enum.UserInputType.Focus] = Enum.PreferredInput.KeyboardAndMouse;

		[Enum.UserInputType.MouseButton1] = Enum.PreferredInput.KeyboardAndMouse;
		[Enum.UserInputType.MouseButton2] = Enum.PreferredInput.KeyboardAndMouse;
		[Enum.UserInputType.MouseButton3] = Enum.PreferredInput.KeyboardAndMouse;
		[Enum.UserInputType.MouseWheel] = Enum.PreferredInput.KeyboardAndMouse;
		[Enum.UserInputType.MouseMovement] = Enum.PreferredInput.KeyboardAndMouse;
		[Enum.UserInputType.Keyboard] = Enum.PreferredInput.KeyboardAndMouse;
		
		[Enum.UserInputType.Touch] = Enum.PreferredInput.Touch;
		[Enum.UserInputType.Accelerometer] = Enum.PreferredInput.Touch;
		[Enum.UserInputType.Gyro] = Enum.PreferredInput.Touch;

		[Enum.UserInputType.Gamepad1] = Enum.PreferredInput.Gamepad;
		[Enum.UserInputType.Gamepad2] = Enum.PreferredInput.Gamepad;
		[Enum.UserInputType.Gamepad3] = Enum.PreferredInput.Gamepad;
		[Enum.UserInputType.Gamepad4] = Enum.PreferredInput.Gamepad;
		[Enum.UserInputType.Gamepad5] = Enum.PreferredInput.Gamepad;
		[Enum.UserInputType.Gamepad6] = Enum.PreferredInput.Gamepad;
		[Enum.UserInputType.Gamepad7] = Enum.PreferredInput.Gamepad;
		[Enum.UserInputType.Gamepad8] = Enum.PreferredInput.Gamepad;
	};

	packseparator = "!";
	packindexers = {
		[1] = Enum.PreferredInput.KeyboardAndMouse;
		[2] = Enum.PreferredInput.Gamepad;
		[3] = Enum.PreferredInput.Touch;
	};

	GamepadService = GamepadService;
	GuiService = GuiService;
	UserInputService = UserInputService;
}

--- 
function inputs.unpack(formatstring: string, sep: string?)
	local t = string.split(formatstring, sep or inputs.packseparator)

	local result = {}
	for index, preferredinput in ipairs(inputs.packindexers) do
		result[preferredinput] = (Enum.KeyCode:FromValue(tonumber(t[index] or "0", 16) or Enum.KeyCode.None.Value) or Enum.KeyCode.None).Value
	end

	return result
end

--- 
function inputs.format(keycode: Enum.KeyCode, preferredinput: Enum.PreferredInput, formatstring: string?, sep: string?)
	local index = table.find(inputs.packindexers, preferredinput)
	assert(index, preferredinput.Name)

	formatstring = formatstring or string.rep(inputs.packseparator, #inputs.packindexers)
	sep = sep or inputs.packseparator

	--- fill non-hexadedcimal w hex equivalent of none keycode enum value \
	--- can just be "0" but directly formatting from the enum feels more stable
	local t = string.split(formatstring, sep)
	for i, _ in ipairs(inputs.packindexers) do
		if type(tonumber(t[i], 16)) ~= "number" then
			t[i] = string.format("%x", Enum.KeyCode.None.Value)
		end
	end
	--- truncate
	for i = #inputs.packindexers + 1, #t, 1 do
		t[i] = nil
	end

	t[index] = string.format("%x", keycode.Value)

	return table.concat(t, sep)
end

--- returns all keybinds bound to `inputobject.KeyCode.Value` \
--- uses conversion table `inputs.inputtypestokeycodes` for converting non-userinputservice compatible keycode enums
function inputs.readkeybindsboundtoinputobject(inputobject: InputObject, keybinds: { {key: string; value: string; [string]: any} })
	local keycode = inputs.inputtypestokeycodes[inputobject.UserInputType] or inputobject.KeyCode
	local enumvalue = keycode.Value
	local preferredinput = inputs.preferredinput

	local result: typeof(keybinds) = table.create(#keybinds)::any
	for i, keybind in ipairs(keybinds) do
		local t = inputs.unpack(keybind.value)
		local pienumvalue = t[preferredinput]

		--- not nil not unknown is match
		if pienumvalue ~= nil and pienumvalue ~= 0 and pienumvalue == enumvalue then
			table.insert(result, keybind)
		end
	end

	return result
end

--- returns first keybind whose `key` matches `key`
function inputs.readkeybindfromkey(key: string, keybinds: { {key: string; value: string; [string]: any} })
	local result
	for i, keybind in ipairs(keybinds) do
		if keybind.key == key then
			result = keybind
		end
	end

	return result
end

--- equivalent to `ContextActionService:BindActionAtPriority(name, f, createtouchbutton, prioritylevel, ...)`
function inputs.bindactionatpriority(name: string, f: (name: string, inputstate: Enum.UserInputState, inputobject: InputObject) -> Enum.ContextActionResult?, createtouchbutton: boolean, prioritylevel: number, ...: Enum.KeyCode | Enum.UserInputType)
	ContextActionService:BindActionAtPriority(name, f, createtouchbutton, prioritylevel, ...)
end

--- equivalent to `ContextActionService:UnbindAction(name)`
function inputs.unbindaction(name: string)
	ContextActionService:UnbindAction(name)
end

--- returns `UserInputService.InputBegan`
function inputs.began()
	return UserInputService.InputBegan
end

--- returns `UserInputService.InputChanged`
function inputs.changed()
	return UserInputService.InputChanged
end

--- returns `UserInputService.InputEnded`
function inputs.ended()
	return UserInputService.InputEnded
end

--- returns `UserInputService.TouchStarted`
function inputs.touchstarted()
	return UserInputService.TouchStarted
end

--- returns `UserInputService.TouchMoved`
function inputs.touchmoved()
	return UserInputService.TouchMoved
end

--- returns `UserInputService.TouchEnded`
function inputs.touchended()
	return UserInputService.TouchEnded
end

--- returns `UserInputService.TouchEnabled`
function inputs.readtouchenabled()
	return UserInputService.TouchEnabled
end

--- returns `UserInputService.TouchTapInWorld`
function inputs.touchtapinworld()
	return UserInputService.TouchTapInWorld
end

--- returns `UserInputService.LasInputTypeChanged`
function inputs.lastinputtypechanged()
	return UserInputService.LastInputTypeChanged
end

--- returns internally-resolved `UserInputService.PreferredInput` signal based on recency
function inputs.preferredinputchanged()
	return script:GetAttributeChangedSignal(inputs.preferredinputflag)
end

--- returns `GuiService.MenuOpened`
function inputs.menuopened()
	return GuiService.MenuOpened
end

--- returns `GuiService.MenuClosed`
function inputs.menuclosed()
	return GuiService.MenuClosed
end

--- returns `UserInputService:GetMouseLocation()`
function inputs.readmouselocation()
	return UserInputService:GetMouseLocation()
end

--- returns `UserInputService:GetMouseDelta()`
function inputs.readmousedelta()
	return UserInputService:GetMouseDelta()
end

--- returns `UserInputService.MouseBehavior`
function inputs.readmousebehavior()
	return UserInputService.MouseBehavior
end

--- equivalent to `UserInputService.MouseBehavior = mousebehavior`
function inputs.writemousebehavior(mousebehavior: Enum.MouseBehavior)
	UserInputService.MouseBehavior = mousebehavior
end

--- returns `UserInputService.MouseIcon`
function inputs.readmouseicon()
	return UserInputService.MouseIcon
end

--- equivalent to `UserInputService.MouseIcon = icon or ""`
function inputs.writemouseicon(icon: string?)
	UserInputService.MouseIcon = icon or ""
end

--- returns `UserInputService.MouseIconEnabled`
function inputs.readmouseiconenabled()
	return UserInputService.MouseIconEnabled
end

--- equivalent to `UserInputService.MouseIconEnabled = enabled`
function inputs.writemouseiconenabled(enabled: boolean)
	UserInputService.MouseIconEnabled = enabled
end

--- returns `GamepadService.GamepadCursorEnabled`
function inputs.readgamepadcursorenabled()
	return GamepadService.GamepadCursorEnabled
end

--- `state == true`: `GamepadService:EnableGamepadCursor(target or nil)` \
--- `state == false`: `GamepadService:DisableGamepadCursor()`
function inputs.writegamepadcursorenabled(state: boolean, target: GuiObject?)
	if state == true then
		--- "Please note that in order to set the cursor to the default position, nil must be passed in as a parameter."
		GamepadService:EnableGamepadCursor(target or nil::any)
	else
		GamepadService:DisableGamepadCursor()
	end
end

--- returns `GamepadService:GetPropertyChangedSignal("GamepadCursorEnabled")`
function inputs.gamepadcursorstatechanged()
	return GamepadService:GetPropertyChangedSignal("GamepadCursorEnabled")
end

--- returns `origin`, `direction`, and `raycastresult` of `camera:ScreenPointToRay(point.X, point.Y)`
function inputs.screenpointraycast(camera: Camera, point: Vector2, raycastparams: RaycastParams, length: number)
	local unitray = camera:ScreenPointToRay(point.X, point.Y)
	local origin, direction = unitray.Origin, unitray.Direction

	return origin, direction, workspace:Raycast(origin, direction * length, raycastparams)
end

if RunService:IsClient() then
	local function updatepreferredinput(userinputtype: Enum.UserInputType)
		local thispreferredinput = inputs.inputtypestopreferredinputs[userinputtype]
		if thispreferredinput == nil then return end
		if inputs.preferredinput ~= thispreferredinput then
			inputs.preferredinput = thispreferredinput

			script:SetAttribute(inputs.preferredinputflag, inputs.preferredinput.Value)
		end
	end

	UserInputService.LastInputTypeChanged:Connect(updatepreferredinput)
	updatepreferredinput(UserInputService:GetLastInputType())
end

return inputs