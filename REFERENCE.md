# 宝石鉴定室 · Gem Lab

Godot 4.8，GL Compatibility。用 F5 运行 [主场景](main.tscn)。点击底部缩略图切换样品，点箭头或短横线翻页，拖动旋转，滚轮缩放。也可点按加减号或横向拖动倍率数字。下方左侧依次为观察镜、自动旋转和姿态复位。右上角可切换三种自然光和一种白炽灯光、打开光学调节或进入专注视图。专注视图隐藏六边形底座和标本信息，方解石保留重影参照线。

- 按 L 启闭 2.5 倍观察镜。移动指针或在屏上拖动镜片。观察镜会用局部相机渲染刻面。方解石的双折射依赖周围背景，因此放大已渲染画面，清晰度受屏幕分辨率限制。
- 按住 C 或观察笔记下的对照键，暂时隐去当前标本的主特征。松手恢复当前调节结果。对照期间暂停自动旋转，光学调节面板打开时停用对照。
- [鉴定界面](ui/gallery.gd)中的切型图由[绘图脚本](ui/cut_view.gd)提取网格冠部边线，玛瑙使用条带示意图。

- 数字 1–5 选择当前页中的标本，左右方向键逐颗切换，Page Up 和 Page Down 翻页。空格切换旋转，R 恢复姿态和倍率，F 切换专注视图，Esc 关闭面板或退出专注视图。
- 每件标本只展开一项观察提示和一条可拖动的滑杆。钻石显示 B–G 色散，方解石显示双折射率。红宝石的荧光增益、祖母绿的包裹体强度和玛瑙的条带密度是模拟参数。其余参数在光学调节中查看，资料参考值和来源见下表。参数按样品暂存，光照方位由整个展台共享，重启后恢复。面板中的“恢复预设”还原当前样品和光照方位，不改光照模式。
- 看火彩时，先旋转钻石找到彩色闪光，再保持姿态把火彩增益降到 0。看双折射时选方解石，把双折射率从 0.172 降到 0，比较背景圆环和菱形的重影。面板中的光照方位以弧度表示。

## 在 Godot 里改文字

1. 双击 [Gallery.tscn](ui/Gallery.tscn)，选中根节点 Gallery，切换到 2D 视图。在检查器的「图鉴」里将「预览编号」设为 1–20。这里使用标本缩略图预览文字排版。运行 [主场景](main.tscn) 才会显示实时光学、底座和完整交互。
2. 在「标本列表」里展开对应的资源，或在文件系统里直接双击 [钻石](catalog/diamond.tres)、[星光蓝宝石](catalog/star_sapphire.tres) 等资源。在「标本文案」里改中文名、英文名、切型、特征标题、观察提示、滑杆名称。观察提示支持回车换行，推荐两三行短句。保存资源即可，改名不需要重命名文件。
3. 在 Gallery 根节点的「界面文字」「版式」「配色」里调整共用标题、按钮、光源名称、字号、偏移、浮现时间和颜色。保留光源和调节名称的顺序，以便它们与各自的功能对应。
4. 直接拖动「标本列表」条目调整顺序。要新增标本，复制一份独立的 .tres，替换 mesh、material、thumbnail，设置初始角度、比例以及特征控制，然后拖入列表。调整材质前也请复制材质，避免改到共享预设。列表每五颗自动分页，缺少网格、材质或缩略图的条目会跳过。

标本资源由 [specimen.gd](ui/specimen.gd) 定义。下表按初始顺序列出各个编辑入口。

| 页 | 标本文案 | 主要特征 | 3D 实例 |
|---|---|---|---|
| 1 | [钻石](catalog/diamond.tres) | 火彩 | [圆形明亮式](addons/gemlab/examples/diamond.tscn) |
| 1 | [红宝石](catalog/ruby.tres) | 铬致荧光 | [椭圆混合式](addons/gemlab/examples/ruby.tscn) |
| 1 | [祖母绿](catalog/emerald.tres) | 花园状包裹体 | [祖母绿式](addons/gemlab/examples/emerald.tscn) |
| 1 | [方解石](catalog/calcite.tres) | 双折射 | [八角阶梯式](addons/gemlab/examples/calcite.tscn) |
| 1 | [玛瑙](catalog/agate.tres) | 生长条带 | [椭圆弧面式](addons/gemlab/examples/agate.tscn) |
| 2 | [星光蓝宝石](catalog/star_sapphire.tres) | 六射星光 | [高弧圆顶](addons/gemlab/examples/star_sapphire.tscn) |
| 2 | [黑欧泊](catalog/black_opal.tres) | 变彩 | [自由弧面](addons/gemlab/examples/black_opal.tscn) |
| 2 | [月光石](catalog/moonstone.tres) | 月光效应 | [椭圆弧面](addons/gemlab/examples/moonstone.tscn) |
| 2 | [虎眼石](catalog/tiger_eye.tres) | 猫眼效应 | [长椭圆弧面](addons/gemlab/examples/tiger_eye.tscn) |
| 2 | [日光石](catalog/sunstone.tres) | 砂金效应 | [枕形弧面](addons/gemlab/examples/sunstone.tscn) |
| 3 | [青金石](catalog/lapis.tres) | 黄铁矿斑点 | [扁圆弧面](addons/gemlab/examples/lapis.tscn) |
| 3 | [西瓜碧玺](catalog/watermelon.tres) | 粉绿分带 | [长八角混合式](addons/gemlab/examples/watermelon.tscn) |
| 3 | [紫黄晶](catalog/ametrine.tres) | 双色分区 | [长阶梯式](addons/gemlab/examples/ametrine.tscn) |
| 3 | [变石](catalog/alexandrite.tres) | 光源变色 | [椭圆明亮式](addons/gemlab/examples/alexandrite.tscn) |
| 3 | [坦桑石](catalog/tanzanite.tres) | 多色性 | [三角明亮式](addons/gemlab/examples/tanzanite.tscn) |
| 4 | [拉长石](catalog/labradorite.tres) | 片状晕彩 | [枕形弧面](addons/gemlab/examples/labradorite.tscn) |
| 4 | [孔雀石](catalog/malachite.tres) | 同心环带 | [椭圆弧面](addons/gemlab/examples/malachite.tscn) |
| 4 | [绿松石](catalog/turquoise.tres) | 围岩网脉 | [水滴弧面](addons/gemlab/examples/turquoise.tscn) |
| 4 | [琥珀](catalog/amber.tres) | 树脂流纹 | [长椭圆弧面](addons/gemlab/examples/amber.tscn) |
| 4 | [珍珠](catalog/pearl.tres) | 珍珠层虹彩 | [正圆珠](addons/gemlab/examples/pearl.tscn) |

## 第四页的抛光材质

折射率用于计算表面反射。以下外观通过局部坐标和光照方向近似，滑杆强度为视觉调节值，没有做光谱标定。

| 标本与资料 | 预设折射率 | 表现方式 |
|---|---|---|
| [拉长石](https://www.gemsociety.org/article/labradorite-jewelry-and-gemstone-information/) | 1.566 | 参考范围 1.560–1.572。层片取向与观察方向决定蓝绿至金色晕彩。 |
| [孔雀石](https://www.gemsociety.org/article/malachite-jewelry-and-gemstone-information/) | 1.850 | 采用块状材料的平均读数。以相互交叠的生长中心模拟绿色环带。 |
| [绿松石](https://www.gia.edu/turquoise) | 1.630 | 参考范围 1.610–1.650。两层不同尺度的暗色网脉模拟残留围岩。 |
| [琥珀](https://www.gia.edu/amber) | 1.540 | 以视线偏移采样树脂流纹与微小气泡，用厚度近似蜜色透光。 |
| [珍珠](https://www.gia.edu/pearl) | 1.600 | 参考范围 1.52–1.69。用方向相关的柔和彩色反射表现珍珠层，预设只取一个有效折射率。 |

## 在自己的场景使用

以下独立实例都以 MeshInstance3D 为根节点，可直接拖入 3D 场景。每个实例的网格和内部求交平面已配套。材质共用 [gem.gdshader](addons/gemlab/optics/gem.gdshader)。建议用透视相机，采用均匀节点缩放，切换样品时让相机在物体外。

| 实例 | 材质 | 网格 | 观察重点 |
|---|---|---|---|
| [钻石](addons/gemlab/examples/diamond.tscn) | [钻石材质](addons/gemlab/materials/diamond.tres) | [明亮式](addons/gemlab/meshes/diamond.res) | 高折射率、全内反射、色散火彩 |
| [红宝石](addons/gemlab/examples/ruby.tscn) | [红宝石材质](addons/gemlab/materials/ruby.tres) | [椭圆刻面](addons/gemlab/meshes/ruby.res) | 红色选择性透射、方向性色调、荧光 |
| [祖母绿](addons/gemlab/examples/emerald.tscn) | [祖母绿材质](addons/gemlab/materials/emerald.tres) | [截角阶梯式](addons/gemlab/meshes/emerald.res) | 偏蓝绿到偏黄绿的变化、花园状包裹体 |
| [方解石](addons/gemlab/examples/calcite.tscn) | [冰洲石材质](addons/gemlab/materials/calcite.tres) | [八角阶梯式](addons/gemlab/meshes/calcite.res) | 宽台面与平行底面保留双折射参照图案 |
| [玛瑙](addons/gemlab/examples/agate.tscn) | [玛瑙材质](addons/gemlab/materials/agate.tres) | [弧面](addons/gemlab/meshes/agate.res) | 橙红与乳白生长带、透光薄边、蜡状光泽 |

换成自己的网格时，先用 [fit.gd](addons/gemlab/optics/fit.gd) 复制材质并重新计算局部几何。把下面的脚本挂在有 Mesh 的 MeshInstance3D 上即可。仅在更换形状时重新计算。单独把现有刻面材质拖到另一种形状会保留旧的内表面。

```gdscript
extends MeshInstance3D

const Fit = preload("res://addons/gemlab/optics/fit.gd")
const Gem = preload("res://addons/gemlab/materials/ruby.tres")

func _ready() -> void:
    var glass := Fit.apply(mesh, Gem)
    glass.set_shader_parameter("density", 1.2)
    material_override = glass
```

- 最合适的是封闭、法线朝外、平面着色的凸多面体。最多支持 96 个不同平面。拟合器合并近似共面的三角形，检测到非凸结构或平面数超限时，以局部包围盒内接椭球估计内部光路，外轮廓仍由真实网格绘制。开放表面、多个壳、骨骼变形不保证正确。高密度模型可提前离线拟合并保存材质。内置切型直接使用构造时的精确平面。只有内置刻面网格的 UV.x 保存到边缘的距离。
- 复制到别的工程时将完整的 `addons/gemlab` 放到目标工程的 `res://addons/gemlab`。方解石需要后方有可辨认的不透明物体。它在主场景中透过的标记由 [日光背景](stage/daylight.gdshader) 绘制。屏幕外物体和透明物体不能由屏幕纹理可靠还原。
- 材质自己计算照明。展台由 [主脚本](main.gd) 同步 DirectionalLight3D 与着色器中的 sun_dir、sunlight、light_energy 和 azimuth。在其他场景中，sun_dir 取指向太阳的世界空间单位向量，例如 directional_light.global_basis.z.normalized()。如要独立修改参数，请先在检查器中将材质设为唯一，或在代码中 duplicate()。
- [构造脚本](tools/cut_stones.gd) 按数学平面生成网格，执行 `godot --headless --script tools/cut_stones.gd` 会覆盖内置网格并更新材质中的几何数据。[缩略图脚本](tools/thumbnails.gd) 通过 Godot 渲染实际样品，需要图形设备。首次导入后可执行 `godot --headless --script tools/check.gd` 做回归检查。

## 参考数据与取值

折射率和双折射率无量纲。对这里的负单轴晶体，ior 取普通光主折射率 nₒ，birefringence 取 nₒ − nₑ 的正值，nₑ 为非普通光主折射率。样品范围不等于同一颗石头上两个主折射率的精确配对。B–G 色散取 n(430.8 nm) − n(686.7 nm)，不使用 F–C 间隔或阿贝数替代。[宝石学色散定义和测量](https://geo.libretexts.org/Bookshelves/Geology/Gemology/07%3A_Optical_Properties_of_Gemstones/7.16%3A_Dispersion)与[宝石色散对照表](https://www.gemselect.com/gem-info/dispersion-chart.php)给出前三种宝石的依据。

| 样品 | 折射率资料 → 预设 ior | 双折射资料 → 预设 | B–G 色散 | 颜色与光学依据 |
|---|---|---|---|---|
| 钻石 | 约 2.42 → 2.417 | 无 → 0 | 0.044 | [GIA 钻石](https://www.gia.edu/diamond)、[GIA 2.417 数据表](https://www.gia.edu/doc/WN97.pdf#page=23)、[亮度、火彩和闪烁](https://4cs.gia.edu/en-us/diamond-cut/)。近无色，转动时的明暗闪烁与彩色火彩分别来自光路变化和色散。 |
| 红宝石 | 1.762–1.770 → 1.770 | 0.008–0.010 → 0.008 | 0.018 | [GIA 红宝石](https://www.gia.edu/ruby)与[致色及荧光](https://www.gia.edu/ruby-description)。铬致红，部分样品有日光激发的红色荧光，铁含量较高时可能减弱。 |
| 祖母绿 | 1.577–1.583 → 1.583 | 0.005–0.009 → 0.006 | 0.014 | [GIA 祖母绿](https://www.gia.edu/emerald)与[颜色、净度和花园状包裹体](https://www.gia.edu/emerald-quality-factor)。绿宝石实例选择绿色绿柱石中的祖母绿，色调与铬、钒、铁有关。 |
| 方解石 | nₒ 1.65834，nₑ 1.48613 → 1.65834 | 约 0.172 → 0.17221 | 普通光 0.02275，非普通光 0.01059 | [波士顿美术馆 CAMEO 冰洲石](https://cameo.mfa.org/wiki/Iceland_spar)、[Gem-A 双折射与晶体方向](https://gem-a.com/wp-content/uploads/2019/07/JoG2019_36_7_corr.pdf#page=74)。室温色散根据下方公式计算。 |
| 玛瑙 | 1.530–1.540 → 1.535 | IGS 列 0.004–0.009，集合体未按同一光轴追迹 | 无单一采用值 | [国际宝石协会折射率表](https://www.gemsociety.org/article/table-refractive-index-double-refraction-gems/)、[西澳地质资料](https://library.dbca.wa.gov.au/static/Journals/080634/080634-25.pdf#page=148)、[JDMIS 玉髓](https://gem.jdmis.edu.sg/materials/chalcedony)。铁化合物可呈橙红色，条带有不同透光程度。预设中关闭宏观双像和火彩，不代表石英微晶的色散为零。 |

### 新增的十种标本

弧面六种用折射率计算表面反射，内部用[局部坐标中的纹理与散射近似](addons/gemlab/optics/phenomena.gdshaderinc)。它们的色散和双像追迹均关闭。下表的破折号表示没有模拟该项。后四种使用[刻面追迹](addons/gemlab/optics/gem.gdshader)，色散值取自 [GemSelect 的色散表](https://www.gemselect.com/gem-info/dispersion-chart.php)。双折射使用主值差的绝对值做双光路近似，不区分光性符号，也不求解双轴晶体的完整偏振传播。

| 标本与资料 | 折射率范围 → 预设 | 双折射预设 | 色散预设 | 观察方法及模拟范围 |
|---|---|---|---|---|
| [星光蓝宝石](https://www.gia.edu/sapphire) | 1.762–1.770 → 1.770 | — | — | [针状包体产生星光](https://www.gia.edu/sapphire-quality-factor)。转动弧面，三组亮线跟随光源和观察方向移动。 |
| [黑欧泊](https://www.gia.edu/opal) | 1.37–1.47 → 1.45 | — | — | 微球有序排列造成变彩。用不同取向的色斑模拟衍射色变化。 |
| [月光石](https://www.gia.edu/moonstone) | 1.518–1.526 → 1.522 | — | — | 长石交替薄层散射，用随视角漂移的蓝晕表现。 |
| [虎眼石](https://www.gia.edu/dam/migrated-assets/docs/doc1/winter-2023-gems-gemology.pdf#page=48) | 文中样品 1.54 → 1.54 | — | — | 纤维取向使成束光带随转动移动。 |
| [日光石](https://www.gia.edu/sunstone) | 拉长石型 1.559–1.568 → 1.565 | — | — | 取俄勒冈铜片型外观，观察砂金闪光。 |
| [青金石](https://www.gia.edu/lapis-lazuli) | 1.500，有时 1.670 → 1.500 | — | — | 深蓝集合体中散布黄铁矿与方解石，滑杆控制金斑。 |
| [西瓜碧玺](https://www.gia.edu/tourmaline) | 1.624–1.644 → 1.644 | 0.020 | 0.017 | [粉心绿边](https://www.gia.edu/tourmaline-description)。设计为沿长轴穿过粉色晶心的窄条，两端保留绿色外层。用局部坐标模拟分带，阶梯冠部与扇形亭部共同产生明暗变化。 |
| [紫黄晶](https://www.gia.edu/ametrine) | 1.544–1.553 → 1.553 | 0.009 | 0.013 | [紫黄两种石英色区](https://www.gia.edu/ametrine-description)，以局部坐标划分吸收系数。 |
| [变石](https://www.gia.edu/alexandrite) | 1.746–1.755 → 1.755 | 0.009 | 0.015 | 切换自然日光和白炽灯光，看[蓝绿至紫红的变化](https://www.gia.edu/alexandrite-description)。色散采用金绿宝石值。 |
| [坦桑石](https://www.gia.edu/tanzanite) | 1.691–1.700 → 1.700 | 0.009 | 0.030 | [不同方向的蓝与紫](https://www.gia.edu/tanzanite-description)，取常见的蓝紫外观。 |

十种新增标本的主滑杆均对应 effect_strength，范围 0–1，为演示强度。光斑、变色、变彩及矿物纹理用于视觉对照，没有实测光谱或显微标定。白炽灯用暖色 RGB 近似。

### 方解石色散复算

按 [Ghosh 1999](https://doi.org/10.1016/S0030-4018(99)00091-7) 和 refractiveindex.info 的[普通光系数](https://raw.githubusercontent.com/polyanskiy/refractiveindex.info-database/master/database/data/main/CaCO3/nk/Ghosh-o.yml)、[非普通光系数](https://raw.githubusercontent.com/polyanskiy/refractiveindex.info-database/master/database/data/main/CaCO3/nk/Ghosh-e.yml)，波长 λ 用 µm，令 x = λ²。

```text
n² = 1 + A + B x / (x − C) + D x / (x − 120)
o   A=0.73358749   B=0.96464345   C=0.0194325203   D=1.82831454
e   A=0.35859695   B=0.82427830   C=0.0106689543   D=0.14429128
λ       0.4308      0.5893      0.6867      n(G) − n(B)
o       1.675774    1.658343    1.653021    0.022753
e       1.494298    1.486130    1.483707    0.010591
```

## 实时近似与美术参数

入射与出射遵循 Snell 折射，临界角之外继续全内反射，界面反射率用 Schlick 近似。每段透射按 exp(−吸收系数 × 归一化距离 × density) 衰减。以模型最大半尺寸作长度单位，因此整体缩放不会改变单位光程的饱和度。中间波段决定切面序列，红蓝方向共享序列，在出射时做五组方向采样。最大追迹次数由 bounces 限制，超过上限用环境近似余光。

- 火彩受切工、入射光、底色和方向影响。fire_gain 是为屏幕可见性设置的色散倍率，1 对应未放大，0 关闭光谱分离。方解石使用两套色散，红宝石和祖母绿的两个偏振方向共用表列色散。双折射用有效折射率、首段偏移和等权混合近似，未做偏振或完整各向异性求解。
- 下表均为人为调色参数。RGB 是归一化吸收系数，数值越高，该通道随路程衰减越快。双组系数随光线与局部 optic_axis 的夹角混合。荧光、包裹体、条带、抛光、底座上的透射光斑和镜头星芒用于视觉对照，无实测光谱或光度标定。玛瑙使用三维条带场和厚度透光近似。

| 预设 | 基础吸收 RGB | 方向性吸收 RGB | 粗糙度 | 火彩增益 | 其他 |
|---|---|---|---|---|---|
| 钻石 | 0.046, 0.021, 0.008 | 同左 | 0.036 | 2.15 | 7 段 |
| 红宝石 | 0.25, 4.03, 2.40 | 0.26, 2.30, 3.52 | 0.056 | 0.83 | 荧光 0.68 |
| 祖母绿 | 3.60, 0.48, 1.04 | 2.42, 0.335, 1.65 | 0.067 | 0.85 | 包裹体 0.52 |
| 方解石 | 0.115, 0.055, 0.026 | 0.110, 0.049, 0.021 | 0.045 | 0.85 | 屏幕透射混合 0.90 |
| 玛瑙 | 由条带场决定 | 无 | 0.235 | 关闭 | 条带密度 7 |

环境高光使用 Greg Zaal 的 [Poly Haven Studio Small 01](https://polyhaven.com/a/studio_small_01)，CC0，另叠加程序化窗光与太阳。鉴定界面使用 [Noto Sans SC](fonts/Sans-OFL.txt) 可变字体和 [Rajdhani SemiBold](fonts/Rajdhani-OFL.txt)。原有的 [Noto Serif SC](fonts/Serif-OFL.txt) 与 [Cormorant Garamond Italic](fonts/Cormorant-OFL.txt) 字体也保留在工程中。常规和粗体共享同一份完整中文字库。
