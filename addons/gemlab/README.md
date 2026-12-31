# GEMLAB 着色器包

将整个 `addons/gemlab` 放到项目根目录，保持路径为 `res://addons/gemlab/`。等待 Godot 导入 HDR 贴图。无需开启插件。

- **直接放置**　将 [examples/diamond.tscn](examples/diamond.tscn) 拖入 3D 场景。每个实例都已配好网格、材质和对应的内部反射面。
- **使用自己的模型**　给带有网格的 MeshInstance3D 挂上 [gem_mesh.gd](gem_mesh.gd)。将 [materials](materials) 下的材质拖进 Preset，运行时会自动复制并拟合。运行中修改了网格或预设，请再调用一次 `refit()`。
- **已有脚本**　在原脚本的 `_ready()` 中调用以下代码。无需每帧计算。

```gdscript
var fit = preload("res://addons/gemlab/optics/fit.gd")
var ruby = preload("res://addons/gemlab/materials/ruby.tres")
material_override = fit.apply(mesh, ruby)
```

## 选一个预设

| 效果 | 文件名（实例用 .tscn，材质用 .tres） |
| --- | --- |
| 火彩、荧光、包裹体 | 钻石 diamond、红宝石 ruby、祖母绿 emerald |
| 双折射、条带 | 方解石 calcite、玛瑙 agate |
| 星光、变彩、月光、猫眼 | 星光蓝宝石 star_sapphire、黑欧泊 black_opal、月光石 moonstone、虎眼石 tiger_eye |
| 金属闪点 | 日光石 sunstone、青金石 lapis |
| 分色、变色、多色性 | 西瓜碧玺 watermelon、紫黄晶 ametrine、变石 alexandrite、坦桑石 tanzanite |
| 片状晕彩 | 拉长石 [labradorite](examples/labradorite.tscn) |
| 同心环带 | 孔雀石 [malachite](examples/malachite.tscn) |
| 围岩网脉 | 绿松石 [turquoise](examples/turquoise.tscn) |
| 树脂流纹 | 琥珀 [amber](examples/amber.tscn) |
| 珍珠层虹彩 | 珍珠 [pearl](examples/pearl.tscn) |

## 常用调节

在材质的 Shader Parameters 中修改。共享实例建议先将材质设为唯一。

| 参数 | 调节效果 |
| --- | --- |
| density | 调高会加强吸收，颜色通常更深 |
| roughness | 调高会让反光变柔和 |
| fire_gain | 放大刻面宝石的色散，0 关闭火彩 |
| azimuth | 旋转环境光，单位为弧度 |
| bounces | 刻面内部反射追踪次数。性能不足时可尝试调低 |

着色器自带环境光，外部灯光不会自动同步。需要跟随方向光时，把 `sun_dir` 设为方向光的 `global_basis.z.normalized()`。变石可将 `sunlight` 在 `Vector3(1, 0.94, 0.83)` 和 `Vector3(1.16, 0.76, 0.38)` 间切换。

方解石后方放一个带图案的不透明物体，才容易看清重影。刻面模型优先使用闭合凸网格和均匀缩放。非凸或超过 96 个不同平面的模型使用椭球近似内部光路。

[完整工程和参数来源](https://github.com/XiaoMuSWW/GEMLAB) · [MIT 许可](LICENSE) · 环境贴图 [Studio Small 01](https://polyhaven.com/a/studio_small_01) 由 Greg Zaal 制作，采用 [CC0](https://polyhaven.com/license)。
