--!strict
--[[
	Theme (cliente) — visual da interface em um lugar só (seção 10)
	Estilo mangá: alto contraste preto e branco, 1 cor de destaque (a do Stand, quando há), contorno
	grosso (UIStroke), corpo manuscrito Kalam e títulos JoJo no atlas próprio.
	Stands nao possuem categorias de raridade; a identidade vem do nome e do modelo.

	API pública: tabela congelada (Colors, Shapes, Fonts, Stroke, Corner, Layer).
	Dependências: nenhuma.
]]

local Theme = {
	Colors = {
		Ink = Color3.fromRGB(14, 12, 18), -- preto do mangá
		Paper = Color3.fromRGB(246, 242, 232), -- branco do papel
		Panel = Color3.fromRGB(18, 18, 21),
		PanelLight = Color3.fromRGB(39, 35, 28),
		Muted = Color3.fromRGB(185, 177, 155),
		Accent = Color3.fromRGB(222, 184, 85), -- dourado dos painéis de referência
		Health = Color3.fromRGB(28, 238, 58),
		HealthLow = Color3.fromRGB(235, 70, 70),
		HealthMid = Color3.fromRGB(255, 193, 38), -- transição gradual da vida
		DamageTrail = Color3.fromRGB(255, 255, 255),
		Ultimate = Color3.fromRGB(255, 196, 40),
		Cooldown = Color3.fromRGB(0, 0, 0),
		Denied = Color3.fromRGB(255, 80, 80),
		Good = Color3.fromRGB(110, 220, 130),
		Locked = Color3.fromRGB(90, 86, 100),
	},
	-- Simbolos geometricos de uso geral.
	Shapes = {
		Circle = "●",
		Diamond = "◆",
		Star = "★",
		Crown = "▲",
		Sun = "◉",
	},
	Fonts = {
		Title = Enum.Font.Kalam,
		Body = Enum.Font.Kalam,
		Hand = Enum.Font.Kalam,
		Digits = Enum.Font.RobotoMono,
		Symbol = Enum.Font.Arimo, -- simbolos e setas
	},
	-- Letra manuscrita firme, próxima aos balões do mangá. Títulos JoJo usam atlas próprio.
	FontFaces = { Manga = Font.new("rbxasset://fonts/families/Kalam.json", Enum.FontWeight.Bold) },
	-- Contador de hits (referência do usuário, 19/11/2026): fora do ouro e preto do HUD de propósito.
	-- Cada texto tem preenchimento em degradê (de cima para baixo), contorno claro e um fio escuro por fora.
	Combo = {
		Number = {
			Font = Font.fromEnum(Enum.Font.Bangers), -- fallback; numero usa o atlas JoJo
            Jojo = true,
			Size = 104,
			Fill = { Color3.fromRGB(255, 150, 205), Color3.fromRGB(255, 50, 150), Color3.fromRGB(222, 18, 112) },
			Stroke = Color3.fromRGB(255, 255, 255),
			StrokeWidth = 4,
			Outline = Color3.fromRGB(46, 8, 34),
			OutlineWidth = 2,
			Rotation = -4,
		},
		Hits = {
			Font = Font.fromEnum(Enum.Font.PermanentMarker),
			Size = 42,
			Fill = { Color3.fromRGB(255, 240, 110), Color3.fromRGB(255, 196, 46), Color3.fromRGB(255, 140, 24) },
			Stroke = Color3.fromRGB(70, 28, 0),
			StrokeWidth = 2,
			Outline = Color3.fromRGB(70, 28, 0),
			OutlineWidth = 0,
			Rotation = -6,
		},
		Rank = {
			Font = Font.new("rbxasset://fonts/families/Kalam.json", Enum.FontWeight.Bold), -- pincel com minúsculas
			Size = 80,
			Fill = { Color3.fromRGB(128, 86, 255), Color3.fromRGB(176, 64, 250), Color3.fromRGB(255, 96, 206) },
			Stroke = Color3.fromRGB(255, 255, 255),
			StrokeWidth = 4,
			Outline = Color3.fromRGB(34, 8, 52),
			OutlineWidth = 2,
			Rotation = -7,
		},
	},
	-- Transparência das superfícies escuras, sem alterar preenchimentos de vida/recarga.
	Surface = { Control = 0.30, Panel = 0.22, Dim = 0.55, Row = 0.28 },
	-- Cores fixas dos botões auxiliares; o ouro antigo continua no contorno.
	ActionColors = {
		Dash = { Background = Color3.fromRGB(19, 78, 99), Accent = Color3.fromRGB(123, 223, 244) },
		Passive = { Background = Color3.fromRGB(77, 37, 112), Accent = Color3.fromRGB(218, 173, 255) },
	},
	Stroke = {
		Thick = 2,
		Thin = 1,
	},
	Corner = 8,
	-- Medidas da referência em 1920×1080; escaladas em conjunto no desktop.
 Layout = { CombatWidth = 322, SlotWidth = 76, SlotHeight = 76, Gap = 6, Bottom = 18, AuxiliaryWidth = 197, AuxiliaryHeight = 10, UltimateWidth = 400, UltimateHeight = 28, AuxiliaryGap = 6, SlotsGap = 12 },
 CombatScale = function(viewport: Vector2): number
  return math.clamp(viewport.X / 1920, .72, 1.25)
 end,
	-- Molde inclinado da vida; brilho do preenchimento fica no SlantedBar.
 Vitals = { Width=540, Height=30, Slant=20, MobileWidth=270, MobileHeight=22, MobileSlant=14 },
	-- DisplayOrder das ScreenGuis (maior fica por cima).
	Layer = {
		Hud = 10,
		Touch = 12,
		Feed = 14,
		Scoreboard = 20,
		Death = 30,
		Menu = 40,
	},
}

return table.freeze(Theme)
