# GEMLAB · Godot 4 宝石着色器

![GEMLAB 红宝石实机渲染](promo/Gem-Lab-Cover.png)

给 3D 模型添加宝石材质，或直接拖入一颗切好的宝石。内含 **19 种预设**，可以观察钻石火彩、方解石双折射、欧泊变彩和蓝宝石星光。已在 Godot 4.8 的 Compatibility 渲染器中测试。

**[下载着色器包](https://github.com/XiaoMuSWW/GEMLAB/releases/latest/download/GEMLAB.zip)** · [下载完整展示工程](https://github.com/XiaoMuSWW/GEMLAB/archive/refs/heads/main.zip) · [参数与资料来源](REFERENCE.md)

## 想在自己的项目里放一颗宝石？

1. 下载着色器包，解压到 Godot 项目根目录，和 `project.godot` 放在同一级。确认能看到 `res://addons/gemlab/`。无需启用编辑器插件。
2. 在 Godot 文件系统中打开 [examples](addons/gemlab/examples)，把 [ruby.tscn](addons/gemlab/examples/ruby.tscn) 拖进 3D 场景。
3. 选中红宝石，按 **F** 聚焦。绕着它转动视角，就能看到刻面反光。要运行场景，请让场景里的 Camera3D 对准它。

想换颜色或调火彩？选中宝石，展开 **Material Override → Shader Parameters**。先将材质设为唯一，避免其他实例一起变化。

## 想给自己的模型上色？

选中带有网格的 `MeshInstance3D`，挂上 [gem_mesh.gd](addons/gemlab/gem_mesh.gd)，将 [materials](addons/gemlab/materials) 中的预设拖到 **Preset**，运行场景即可。默认预设为钻石。已有脚本的节点可直接在原脚本里调用以下方法。

```gdscript
extends MeshInstance3D

const Fit = preload("res://addons/gemlab/optics/fit.gd")
const Ruby = preload("res://addons/gemlab/materials/ruby.tres")

func _ready() -> void:
    var gem := Fit.apply(mesh, Ruby)
    gem.set_shader_parameter("density", 1.2)
    material_override = gem
```

封闭、凸起、法线朝外的刻面模型效果最好。换模型后要重新拟合，直接复用其他切型的材质会沿用旧的内部反射面。非凸或超过 96 个不同平面的网格会使用椭球近似。[更多使用提示](addons/gemlab/README.md)

## 想先看看效果？

用 Godot 4.8 导入完整工程的 [project.godot](project.godot)，等待资源导入完成后按 **F5**。拖动旋转，滚轮缩放，点击底部缩略图切换宝石。

| 操作 | 效果 |
| --- | --- |
| 按住 C | 暂时关掉当前宝石的特征，松开恢复 |
| L | 打开或关闭 2.5 倍观察镜 |
| 空格 / R | 自动旋转 / 恢复初始角度 |
| F | 进入或退出专注视图 |

试试第三页的变石。把右上角的自然日光切换为白炽灯光，观察它从蓝绿色转为紫红色。要编辑说明文字，打开 [Gallery.tscn](ui/Gallery.tscn)，在根节点的「标本列表」里展开对应标本。

光学效果为实时渲染近似。完整参数、模拟范围、参考资料和开发工具见 [详细参考](REFERENCE.md)。

## 许可

GEMLAB 原创代码、着色器、预设和网格采用 [MIT](LICENSE)。随附的 HDR、字体和 Godot 标识保留[各自的许可与署名](THIRD_PARTY.md)。
