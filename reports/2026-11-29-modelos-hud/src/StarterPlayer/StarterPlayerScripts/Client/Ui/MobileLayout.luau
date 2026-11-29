--!strict
-- Medidas compartilhadas pelo HUD e pelos controles móveis.
-- A faixa de combate segue a composição do PC; ações laterais liberam o centro.
local MobileLayout={
 Slot=44,Gap=4,Bottom=14,
 AuxiliaryHeight=24,AuxiliaryVisualHeight=6,
 UltimateWidth=236,UltimateHeight=16,TitleHeight=16,TitleGap=2,
 NavSize=34,NavGap=6,
 ActionSize=42,
}
-- Em retratos estreitos, reserva o rodapé dos controles nativos de movimento/pulo.
function MobileLayout.bottom(viewport: Vector2): number
 return if viewport.X<380 and viewport.X<viewport.Y then 92 else MobileLayout.Bottom
end
function MobileLayout.sideLift(viewport: Vector2): number
 return MobileLayout.bottom(viewport)-MobileLayout.Bottom
end
function MobileLayout.statusBottom(viewport: Vector2): number
 return MobileLayout.bottom(viewport)+MobileLayout.Slot+4+MobileLayout.AuxiliaryHeight+4
end
function MobileLayout.auxiliaryBottom(viewport: Vector2): number
 return MobileLayout.bottom(viewport)+MobileLayout.Slot+4+MobileLayout.AuxiliaryHeight/2
end
return table.freeze(MobileLayout)
