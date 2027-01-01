--!strict
-- Server-authored catalog used to validate ownership, devices, and material grants.
return table.freeze({
	Weapons = table.freeze({
		TrailBlade = table.freeze({Id = "TrailBlade", DisplayName = "Trail Blade", Category = "Blade"}),
	}),
	CaptureDevices = table.freeze({
		BasicCapsule = table.freeze({Id = "BasicCapsule", DisplayName = "Basic Capsule"}),
	}),
	Materials = table.freeze({
		FernLeaf = table.freeze({Id = "FernLeaf", DisplayName = "Fern Leaf"}),
		RiverStone = table.freeze({Id = "RiverStone", DisplayName = "River Stone"}),
		ThornScale = table.freeze({Id = "ThornScale", DisplayName = "Thorn Scale"}),
		Emberglass = table.freeze({Id = "Emberglass", DisplayName = "Emberglass"}),
	}),
})