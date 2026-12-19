## Identidade visual da interface: azul-noite, roxo e detalhes brilhantes em ciano/dourado.
## Funções utilitárias para montar telas por código (sem depender de cenas .tscn).
class_name UiKit
extends RefCounted

const BG := Color(0.05, 0.05, 0.12, 0.92)
const BG2 := Color(0.09, 0.08, 0.2, 0.95)
const LINE := Color(0.45, 0.55, 1.0, 0.65)
const CYAN := Color(0.45, 0.85, 1.0)
const VIOLET := Color(0.66, 0.45, 1.0)
const GOLD := Color(1.0, 0.78, 0.3)
const RED := Color(1.0, 0.35, 0.42)
const TEXT := Color(0.9, 0.93, 1.0)
const DIM := Color(0.62, 0.66, 0.82)

static var _theme: Theme
static var font_body: Font
static var font_bold: Font
static var font_title: Font

static func theme() -> Theme:
	if _theme:
		return _theme
	font_body = load("res://assets/fonts/Rajdhani-SemiBold.ttf")
	font_bold = load("res://assets/fonts/Rajdhani-Bold.ttf")
	font_title = load("res://assets/fonts/RussoOne-Regular.ttf")
	var t := Theme.new()
	t.default_font = font_body
	t.default_font_size = 24
	t.set_color("font_color", "Label", TEXT)
	t.set_color("font_outline_color", "Label", Color(0.02, 0.02, 0.06))
	t.set_constant("outline_size", "Label", 4)
	# botões
	var n := box(Color(0.12, 0.12, 0.28, 0.95), LINE, 10, 2)
	var h := box(Color(0.18, 0.18, 0.42, 0.98), CYAN, 10, 2)
	var p := box(Color(0.3, 0.22, 0.6, 1.0), CYAN, 10, 3)
	var dis := box(Color(0.1, 0.1, 0.16, 0.8), Color(0.3, 0.3, 0.4, 0.5), 10, 1)
	for s in [n, h, p, dis]:
		s.content_margin_left = 18
		s.content_margin_right = 18
		s.content_margin_top = 8
		s.content_margin_bottom = 8
	t.set_stylebox("normal", "Button", n)
	t.set_stylebox("hover", "Button", h)
	t.set_stylebox("pressed", "Button", p)
	t.set_stylebox("disabled", "Button", dis)
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_font("font", "Button", font_bold)
	t.set_font_size("font_size", "Button", 26)
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_disabled_color", "Button", Color(0.5, 0.5, 0.6))
	t.set_stylebox("panel", "PanelContainer", box(BG, LINE, 14, 2))
	t.set_stylebox("panel", "Panel", box(BG, LINE, 14, 2))
	# barras de rolagem e sliders
	t.set_stylebox("scroll", "VScrollBar", box(Color(0.1, 0.1, 0.2, 0.6), Color(0, 0, 0, 0), 6, 0))
	t.set_stylebox("grabber", "VScrollBar", box(Color(0.4, 0.45, 0.9, 0.9), Color(0, 0, 0, 0), 6, 0))
	t.set_stylebox("grabber_highlight", "VScrollBar", box(CYAN, Color(0, 0, 0, 0), 6, 0))
	t.set_stylebox("slider", "HSlider", box(Color(0.15, 0.15, 0.3), LINE, 6, 1))
	t.set_stylebox("grabber_area", "HSlider", box(VIOLET, Color(0, 0, 0, 0), 6, 0))
	t.set_stylebox("grabber_area_highlight", "HSlider", box(CYAN, Color(0, 0, 0, 0), 6, 0))
	_theme = t
	return t

static func box(bg: Color, border: Color, radius := 10, bw := 2) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(radius)
	s.anti_aliasing = true
	s.shadow_color = Color(border.r, border.g, border.b, 0.18)
	s.shadow_size = 6 if bw > 0 else 0
	return s

static func label(text: String, size := 24, color := TEXT, font: Font = null) -> Label:
	theme()
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if font:
		l.add_theme_font_override("font", font)
	return l

static func title(text: String, size := 40, color := CYAN) -> Label:
	theme()
	return label(text, size, color, font_title)

static func button(text: String, cb: Callable, min_w := 0.0, size := 26) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(min_w, 56)
	b.add_theme_font_size_override("font_size", size)
	b.pressed.connect(func():
		Audio.sfx("ui")
		cb.call())
	return b

static func panel(bg := BG, border := LINE) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := box(bg, border, 14, 2)
	sb.content_margin_left = 20
	sb.content_margin_right = 20
	sb.content_margin_top = 16
	sb.content_margin_bottom = 16
	p.add_theme_stylebox_override("panel", sb)
	return p

static func vbox(sep := 10) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	return v

static func hbox(sep := 10) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	return h

## Barra de progresso desenhada (vida, chakra, XP).
static func bar(color: Color, w := 300.0, h := 20.0) -> ProgressBar:
	var b := ProgressBar.new()
	b.custom_minimum_size = Vector2(w, h)
	b.show_percentage = false
	var bg := box(Color(0.04, 0.04, 0.1, 0.9), Color(color.r, color.g, color.b, 0.55), 6, 2)
	var fg := box(color, Color(0, 0, 0, 0), 5, 0)
	fg.shadow_size = 0
	b.add_theme_stylebox_override("background", bg)
	b.add_theme_stylebox_override("fill", fg)
	return b

## Fundo escuro em tela cheia para menus (bloqueia toques no jogo).
static func dimmer(alpha := 0.6) -> ColorRect:
	var c := ColorRect.new()
	c.color = Color(0.02, 0.02, 0.06, alpha)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_STOP
	return c

## Prende um controle a um ponto da tela (âncora 0..1) com deslocamento em pixels.
## Funciona em qualquer proporção de tela (16:9, 18:9, 20:9, tablets).
static func place(c: Control, anchor: Vector2, off: Vector2, sz := Vector2.ZERO) -> void:
	c.anchor_left = anchor.x
	c.anchor_right = anchor.x
	c.anchor_top = anchor.y
	c.anchor_bottom = anchor.y
	c.offset_left = off.x
	c.offset_top = off.y
	c.offset_right = off.x + sz.x
	c.offset_bottom = off.y + sz.y
	if anchor.x >= 1.0:
		c.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	elif anchor.x > 0.0:
		c.grow_horizontal = Control.GROW_DIRECTION_BOTH
	if anchor.y >= 1.0:
		c.grow_vertical = Control.GROW_DIRECTION_BEGIN

static func center(child: Control) -> CenterContainer:
	var c := CenterContainer.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.add_child(child)
	return c
