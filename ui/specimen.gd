@tool
class_name GemSpecimen
extends Resource

@export_group("标本文案")
@export var 中文名: String
@export var 英文名: String
@export var 切型: String
@export var 特征标题: String
## 可直接换行。界面也会按实际宽度自动折行。
@export_multiline var 观察提示: String
@export var 滑杆名称: String

@export_group("展示")
@export var mesh: Mesh
@export var material: ShaderMaterial
@export var thumbnail: Texture2D
@export var 初始角度: Vector3
@export_range(0.1,2.0,0.01) var 展示比例:=1.0
@export var 悬浮高度:=0.0
@export var 反光颜色:=Color.WHITE
@export_range(0,1) var 透光强度:=1.0
@export var 启用闪光:=false
@export var 重影参照线:=false

@export_group("特征控制")
@export_enum("disp","glow","branch","double","bands","star","prism","moon","eye","fleck","zone") var 图标: String="prism"
@export_enum("dispersion","fluorescence","inclusions","birefringence","band_scale","effect_strength") var 滑杆参数: String="effect_strength"
@export_enum("fire_gain","fluorescence","inclusions","birefringence","show_bands","effect_strength") var 对照参数: String="effect_strength"
@export var 最小值:=0.0
@export var 最大值:=1.0
@export_range(0,5) var 小数位:=2

func usable() -> bool:
	return mesh!=null and material!=null and thumbnail!=null
