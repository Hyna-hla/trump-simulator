# 川普模拟器：迈向超人之路 (Road to Superman)

基于 **Godot 4.7 (Forward+ Vulkan + Jolt Physics 3D)** 与 **Blender 5.3 高精度非共面建模** 制作的 3D 立体集会生存进化游戏。

## 快速运行方式

1. **一键直接启动**：双击项目根目录下的 `run_game.bat`。
2. **Godot 编辑器打开**：打开 Steam 版 Godot Engine 4.7，导入本目录下的 `project.godot` 并按 `F5` 运行。

## 核心玩法与特色

- **3D 开放街区多路线突围（类《黑洞大作战》立体城市网格）**：25 个随机生成的立体街区（蓝宝石摩天楼、新古典政府大楼、**自带隐秘穿行小巷的双子楼**、樱花口袋公园）组成开放十字街网。高楼能真实阻挡狙击视线与弹道，可自由选择走主干道、钻小巷、穿公园或飞越楼顶抵达远端演讲台麦克风！
- **加长林肯防弹总统专车 & 底盘定时炸弹抉择**：开局坐进停在白宫门口的 8.8 米加长林肯防弹专车，但底盘已被安放定时炸弹！既可开局按 `F` 直接弃车徒步潜行，也可踩油门极速撞碎路障与无人机，在倒计时归零前按 `F` **潇洒飞身跳车**，让无人专车冲入敌群连环引爆！
- **高楼随机狙击手与路面随机陷阱**：街区各高楼天台随机刷新红外狙击手居高临下封锁街道；路面随机生成 **红外感应地雷**、**升降破胎地刺带**、**街口激光绊线网** 与 **可连环引爆的高爆油桶阵**。
- **距离麦克风指数暴富 & 四系超人天赋树**：越靠近目标演讲台麦克风，推进奖金与金币倍率指数飙升；每次抵达麦克风后下一场演讲点将在城市新广场刷新并提升全城警戒（武装直升机 ➔ 泰坦街区机甲 ➔ 轨道激光与外星飞碟入侵）。死后通过 16 节点四系天赋树逐步进化为飞越摩天楼的氪星超人！

## 操作键位

| 按键 | 功能 |
|------|------|
| `W / A / S / D`（或方向键） | 360° 全向驾驶加长林肯专车 / 徒步穿梭街区小巷 |
| `F` / `G` | 上下加长林肯专车 / 行驶中**飞身跳车**（也可开局直接弃车徒步） |
| `Shift` / `鼠标右键` | 经典“歪头闪避”无敌冲刺（擦弹触发记者抓拍名场面） |
| `Space` | 跳过地刺与激光网 ➔ 多段跳 ➔ 解锁红披风后**直飞摩天大楼楼顶** |
| `Ctrl` / `C` | 飞行状态下快速俯冲下降 |
| `鼠标左键` / `Q` | 发射双目热视线激光 / 切换自动锁定目标 |
| `E` / `R` | 释放超级咆哮清场震波 / 开启太阳神超载金身 |

## Asset Manifest

| Name | Description | Size | Path | Cost |
|------|-------------|------|------|------|
| trump_character | Articulated high-poly character rig with toggleable Red Cap, Gold Sneakers, Chest Armor, Crimson Cape & Eye Glows | 1.88m tall | assets/models/trump_character.glb | local (Blender 5.3) |
| white_house | Neoclassical White House South Portico, East/West Wings, Fluted Columns & South Lawn Fountain | 52m x 22m x 20m | assets/models/white_house.glb | local (Blender 5.3) |
| road_segment | Partitioned zero-Z-fighting boulevard chunk with red carpet, streetlamps, bleachers, cheering crowd & cypress trees | 76m wide x 40m long | assets/models/road_segment.glb | local (Blender 5.3) |
| rally_podium | Presidential rally stage with ramps, mahogany lectern, teleprompters, monumental arch & twin golden microphones | 14.4m wide x 11.7m tall | assets/models/rally_podium.glb | local (Blender 5.3) |
| limo_lincoln | 8.8m Stretch Armored Presidential Lincoln Limousine with fender flags & underbody C4 bomb | 8.8m long x 2.2m wide | assets/models/limo_lincoln.glb | local (Blender 5.3) |
| bldg_glass_tower | Sapphire glass high-rise skyscraper with steel mullions & rooftop helipad | 22m x 22m x 20.5m | assets/models/bldg_glass_tower.glb | local (Blender 5.3) |
| bldg_neoclassical | Limestone executive mid-rise building with storefronts & awnings | 22m x 22m x 12m | assets/models/bldg_neoclassical.glb | local (Blender 5.3) |
| bldg_alley_complex | Twin terracotta & sandstone buildings split by a 5.6m walkable shortcut alley | 22m x 22m x 14.5m | assets/models/bldg_alley_complex.glb | local (Blender 5.3) |
| bldg_park_block | Cherry-blossom & oak cross-path urban pocket park block | 22m x 22m x 4.5m | assets/models/bldg_park_block.glb | local (Blender 5.3) |
| trap_landmine | Octagonal proximity landmine with hazard ring & pulsing red dome | 1.76m diameter | assets/models/trap_landmine.glb | local (Blender 5.3) |
| trap_spikes | Roadblock spike strip with 26 steel armor-piercing spikes | 5.4m wide | assets/models/trap_spikes.glb | local (Blender 5.3) |
| trap_laser_gate | Twin tactical pylons with 3 horizontal red laser tripwires | 5.3m wide x 1.85m tall | assets/models/trap_laser_gate.glb | local (Blender 5.3) |
| trap_barrels | Trio of red high-explosive hazard drums | 1.8m cluster | assets/models/trap_barrels.glb | local (Blender 5.3) |
| coin_dollar | Beveled golden dollar medallion with double-sided raised `$` relief | 0.88m tall | assets/models/coin_dollar.glb | local (Blender 5.3) |
| cash_briefcase | Executive gold-strapped VIP donation briefcase | 0.72m wide x 0.65m tall | assets/models/cash_briefcase.glb | local (Blender 5.3) |
| shield_pickup | Kryptonian energy icosphere inside dual non-intersecting golden gyro rings | 0.96m diameter | assets/models/shield_pickup.glb | local (Blender 5.3) |
| enemy_sniper | Dark-suit tactical marksman aiming scoped sniper rifle | 1.78m tall | assets/models/enemy_sniper.glb | local (Blender 5.3) |
| enemy_drone | Quad-rotor carbon hunter drone with shrouded rotors & optic sensor | 2.0m span | assets/models/enemy_drone.glb | local (Blender 5.3) |
| enemy_gunship | Angular stealth attack helicopter with main rotor, stub wings & rocket pods | 4.8m rotor x 5.2m long | assets/models/enemy_gunship.glb | local (Blender 5.3) |
| enemy_mech | Heavy bipedal Titan assault mech with swivel torso & dual plasma cannons | 4.5m tall | assets/models/enemy_mech.glb | local (Blender 5.3) |
| enemy_ufo | Alien dreadnought saucer with violet bridge dome & rotating plasma rim nodes | 6.8m diameter x 1.8m tall | assets/models/enemy_ufo.glb | local (Blender 5.3) |
| proj_bullet | Supersonic brass-and-crimson sniper slug | 0.70m long | assets/models/proj_bullet.glb | local (Blender 5.3) |
| proj_missile | Finned tactical cruise warhead missile | 1.35m long | assets/models/proj_missile.glb | local (Blender 5.3) |
| coin | Retro coin pickup chime | 0.57 s one-shot | assets/audio/coin.wav | local (earshot) |
| jackpot | Marimba rally speech milestone reward figure | 1.80 s one-shot | assets/audio/jackpot.wav | local (earshot) |
| dodge | Crisp fast stick whoosh for head-tilt dodge | 0.30 s one-shot | assets/audio/dodge.wav | local (earshot) |
| graze_shutter | Camera shutter press photo flash | 0.39 s one-shot | assets/audio/graze_shutter.wav | local (earshot) |
| gunshot | Sniper rifle crack bang | 1.49 s one-shot | assets/audio/gunshot.wav | local (earshot) |
| explosion | Heavy missile / mech / UFO explosion | 2.34 s one-shot | assets/audio/explosion.wav | local (earshot) |
| hurt | Heavy impact hit | 0.53 s one-shot | assets/audio/hurt.wav | local (earshot) |
| ricochet | Steel chest bullet deflection blade ring | 0.36 s one-shot | assets/audio/ricochet.wav | local (earshot) |
| shockwave | Sonic rally shockwave boom | 0.47 s one-shot | assets/audio/shockwave.wav | local (earshot) |
| laser_fire | Kryptonian heat vision laser pulse | 1.17 s one-shot | assets/audio/laser_fire.wav | local (earshot) |
| ui_click | Mechanical key press UI click | 0.32 s one-shot | assets/audio/ui_click.wav | local (earshot) |
| ui_upgrade | Talent upgrade confirmation shutter | 0.36 s one-shot | assets/audio/ui_upgrade.wav | local (earshot) |
| rally_bed | Playful energetic background loop | 16.0 s loop | assets/audio/rally_bed.wav | local (earshot) |
