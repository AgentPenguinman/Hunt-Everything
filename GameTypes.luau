--!strict
-- Shared data contracts. Definitions are authored server-side and replicated read-only.
export type Rarity = "Common" | "Uncommon" | "Rare" | "Epic" | "Legendary" | "Mythical" | "Secret" | "Divine"

export type CreatureDefinition = {
	Id: string,
	DisplayName: string,
	Rarity: Rarity,
	RegionId: string,
	BehaviorId: string,
	ResearchClues: {string},
	Weaknesses: {string},
	Resistances: {string},
}

export type RegionDefinition = {
	Id: string,
	DisplayName: string,
	Subareas: {string},
	Hazards: {string},
	CreatureIds: {string},
}
